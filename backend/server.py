#!/usr/bin/env python3
"""
Wavr Backend Server
Handles YouTube & Spotify downloads via yt-dlp.
Run: python server.py
Default port: 8000
"""

import os
import uuid
import json
import asyncio
from pathlib import Path
from typing import Optional

from fastapi import FastAPI, HTTPException, BackgroundTasks
from fastapi.responses import FileResponse, JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import yt_dlp

# ── Config ──────────────────────────────────────────────────────────────────

DOWNLOADS_DIR = Path("downloads")
DOWNLOADS_DIR.mkdir(exist_ok=True)

DB_FILE = Path("tracks.json")

app = FastAPI(title="Wavr Backend", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── In-memory track DB ───────────────────────────────────────────────────────

def load_tracks() -> list[dict]:
    if DB_FILE.exists():
        try:
            return json.loads(DB_FILE.read_text())
        except Exception:
            return []
    return []

def save_tracks(tracks: list[dict]):
    DB_FILE.write_text(json.dumps(tracks, indent=2))

tracks_db: list[dict] = load_tracks()

# ── Models ────────────────────────────────────────────────────────────────────

class DownloadRequest(BaseModel):
    url: str

class InfoRequest(BaseModel):
    url: str

# ── yt-dlp helpers ───────────────────────────────────────────────────────────

YDL_OPTS_BASE = {
    "format": "bestaudio/best",
    "postprocessors": [{
        "key": "FFmpegExtractAudio",
        "preferredcodec": "mp3",
        "preferredquality": "192",
    }],
    "outtmpl": str(DOWNLOADS_DIR / "%(id)s.%(ext)s"),
    "quiet": True,
    "no_warnings": True,
    "extract_flat": False,
}


def get_info(url: str) -> dict:
    with yt_dlp.YoutubeDL({"quiet": True, "no_warnings": True}) as ydl:
        info = ydl.extract_info(url, download=False)
        return info or {}


def download_track(url: str, track_id: str) -> dict:
    opts = dict(YDL_OPTS_BASE)
    opts["outtmpl"] = str(DOWNLOADS_DIR / f"{track_id}.%(ext)s")

    with yt_dlp.YoutubeDL(opts) as ydl:
        info = ydl.extract_info(url, download=True)
        if info is None:
            raise ValueError("Could not extract info")

        # Find the output file
        file_path = None
        for ext in ("mp3", "m4a", "opus", "webm", "ogg"):
            p = DOWNLOADS_DIR / f"{track_id}.{ext}"
            if p.exists():
                file_path = str(p)
                break

        title = info.get("title", "Unknown")
        artist = info.get("uploader") or info.get("channel") or "Unknown"
        # Try to get proper artist from track metadata
        if info.get("artist"):
            artist = info["artist"]
        if info.get("creator"):
            artist = info["creator"]

        # Detect source
        source = "youtube"
        webpage_url = info.get("webpage_url", url)
        if "spotify" in webpage_url:
            source = "spotify"

        return {
            "id": track_id,
            "title": title,
            "artist": artist,
            "album": info.get("album"),
            "duration": info.get("duration", 0),
            "thumbnail": info.get("thumbnail"),
            "file_path": file_path,
            "source": source,
            "url": url,
        }

# ── Routes ────────────────────────────────────────────────────────────────────

@app.get("/health")
async def health():
    return {"status": "ok", "version": "1.0.0"}


@app.post("/info")
async def get_url_info(req: InfoRequest):
    try:
        info = get_info(req.url)
        return {
            "title": info.get("title", "Unknown"),
            "artist": info.get("uploader") or info.get("channel") or "Unknown",
            "duration": info.get("duration", 0),
            "thumbnail": info.get("thumbnail"),
            "source": "spotify" if "spotify" in req.url else "youtube",
        }
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))


@app.post("/download")
async def download(req: DownloadRequest, background_tasks: BackgroundTasks):
    track_id = str(uuid.uuid4())[:8]
    try:
        track = download_track(req.url, track_id)
        # Persist
        tracks_db.append(track)
        save_tracks(tracks_db)
        return track
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Download failed: {str(e)}")


@app.get("/downloads")
async def list_downloads():
    # Verify files still exist
    valid = []
    changed = False
    for t in tracks_db:
        fp = t.get("file_path")
        if fp and Path(fp).exists():
            valid.append(t)
        else:
            changed = True
    if changed:
        tracks_db.clear()
        tracks_db.extend(valid)
        save_tracks(tracks_db)
    return valid


@app.delete("/downloads/{track_id}")
async def delete_download(track_id: str):
    global tracks_db
    track = next((t for t in tracks_db if t["id"] == track_id), None)
    if not track:
        raise HTTPException(status_code=404, detail="Track not found")

    fp = track.get("file_path")
    if fp and Path(fp).exists():
        Path(fp).unlink()

    tracks_db = [t for t in tracks_db if t["id"] != track_id]
    save_tracks(tracks_db)
    return {"deleted": True}


@app.get("/stream/{track_id}")
async def stream(track_id: str):
    track = next((t for t in tracks_db if t["id"] == track_id), None)
    if not track:
        raise HTTPException(status_code=404, detail="Track not found")
    fp = track.get("file_path")
    if not fp or not Path(fp).exists():
        raise HTTPException(status_code=404, detail="File not found")
    return FileResponse(fp, media_type="audio/mpeg")


# ── Playlist endpoint ────────────────────────────────────────────────────────

@app.post("/download/playlist")
async def download_playlist(req: DownloadRequest):
    """Download all tracks from a YouTube playlist or Spotify album."""
    try:
        info = get_info(req.url)
        entries = info.get("entries", [])
        if not entries:
            # Single track fallback
            track_id = str(uuid.uuid4())[:8]
            track = download_track(req.url, track_id)
            tracks_db.append(track)
            save_tracks(tracks_db)
            return {"tracks": [track], "total": 1}

        results = []
        for entry in entries:
            if not entry:
                continue
            track_id = str(uuid.uuid4())[:8]
            try:
                entry_url = entry.get("url") or entry.get("webpage_url", "")
                if not entry_url:
                    continue
                track = download_track(entry_url, track_id)
                tracks_db.append(track)
                results.append(track)
            except Exception:
                continue

        save_tracks(tracks_db)
        return {"tracks": results, "total": len(results)}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


# ── Entry point ──────────────────────────────────────────────────────────────

if __name__ == "__main__":
    import uvicorn
    import socket

    # Show local IP for easy config
    hostname = socket.gethostname()
    local_ip = socket.gethostbyname(hostname)
    print(f"\n{'='*50}")
    print(f"  Wavr Backend Server")
    print(f"{'='*50}")
    print(f"  Local:   http://localhost:8000")
    print(f"  Network: http://{local_ip}:8000")
    print(f"  Enter the Network URL in Wavr → Settings → Backend URL")
    print(f"{'='*50}\n")

    uvicorn.run(app, host="0.0.0.0", port=8000)
