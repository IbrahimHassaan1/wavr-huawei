# Wavr Backend

Python server that handles YouTube & Spotify downloads.

## Setup

```bash
# 1. Install Python 3.10+
# 2. Install ffmpeg (required for audio conversion)
#    macOS: brew install ffmpeg
#    Ubuntu: sudo apt install ffmpeg
#    Windows: https://ffmpeg.org/download.html

# 3. Install Python dependencies
pip install -r requirements.txt

# 4. Run the server
python server.py
```

The server prints your local IP on startup.  
Copy it into **Wavr → Settings → Backend URL** (e.g. `http://192.168.1.100:8000`).  
Your phone and computer must be on the same WiFi network.

## Endpoints

| Method | Path | Description |
|--------|------|-------------|
| GET | /health | Health check |
| POST | /info | Get track metadata without downloading |
| POST | /download | Download a single track |
| POST | /download/playlist | Download a playlist/album |
| GET | /downloads | List all downloaded tracks |
| DELETE | /downloads/{id} | Delete a downloaded track |
| GET | /stream/{id} | Stream audio file |
