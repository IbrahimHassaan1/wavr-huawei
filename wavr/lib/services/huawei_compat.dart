import 'dart:io';
import 'package:flutter/services.dart';

/// Helpers for reliable background playback on Huawei devices (EMUI /
/// HarmonyOS 2-4, including the MatePad SE), which aggressively kill
/// background services and notifications to save battery. None of this
/// touches HMS Core / AppGallery APIs — it's a plain platform channel to
/// Android's own PowerManager and Settings intents, so it's safe to call
/// on any Android device (it's a no-op there) and works without any
/// Huawei SDK dependency.
class HuaweiCompat {
  static const _channel = MethodChannel('com.wavr.app/battery');

  /// True if the OEM build looks like Huawei/Honor (EMUI or HarmonyOS
  /// 2-4, which are still AOSP-based and run this Flutter APK directly).
  static Future<bool> get isHuaweiDevice async {
    if (!Platform.isAndroid) return false;
    try {
      final manufacturer =
          await _channel.invokeMethod<String>('getManufacturer') ?? '';
      final lower = manufacturer.toLowerCase();
      return lower.contains('huawei') || lower.contains('honor');
    } catch (_) {
      return false;
    }
  }

  /// Whether the app is currently exempt from battery optimization.
  static Future<bool> get isIgnoringBatteryOptimizations async {
    if (!Platform.isAndroid) return true;
    try {
      return await _channel
              .invokeMethod<bool>('isIgnoringBatteryOptimizations') ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system dialog asking the user to exempt Wavr from battery
  /// optimization. Required on most Huawei devices for music to keep
  /// playing reliably with the screen off or the app backgrounded.
  static Future<void> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (_) {
      // Silently ignore — not fatal, playback just may be less reliable.
    }
  }

  /// Opens Huawei's "Launch" / App Launch Management settings screen if
  /// available (Settings → Battery → App launch). This is the EMUI-specific
  /// screen that controls whether an app may auto-launch / run in the
  /// background / receive notifications, separate from the standard
  /// Android battery-optimization dialog. Falls back to the generic
  /// application details screen if not present (e.g. on non-Huawei
  /// Android or on HarmonyOS NEXT where this activity doesn't exist).
  static Future<void> openHuaweiLaunchSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openHuaweiLaunchSettings');
    } catch (_) {
      // Fall through silently; user can still find it manually.
    }
  }
}
