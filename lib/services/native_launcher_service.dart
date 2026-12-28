import 'package:flutter/services.dart';

import '../models/app_entry.dart';

class NativeLauncherService {
  NativeLauncherService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('com.omon.launcher/native');

  final MethodChannel _channel;

  void setNativeCallbacks({
    VoidCallback? onHomePressed,
    VoidCallback? onAppsChanged,
    VoidCallback? onLauncherResumed,
    VoidCallback? onWallpaperColorsChanged,
  }) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onHomePressed':
          onHomePressed?.call();
          break;
        case 'onAppsChanged':
          onAppsChanged?.call();
          break;
        case 'onLauncherResumed':
          onLauncherResumed?.call();
          break;
        case 'onWallpaperColorsChanged':
          onWallpaperColorsChanged?.call();
          break;
      }
    });
  }

  Future<List<AppEntry>> getInstalledApps() async {
    final result = await _channel.invokeMethod<List<Object?>>(
      'getInstalledApps',
    );
    if (result == null) return const <AppEntry>[];
    return result
        .whereType<Map<Object?, Object?>>()
        .map(AppEntry.fromMap)
        .where((e) => e.packageName.isNotEmpty)
        .toList(growable: false);
  }

  Future<Map<String, Uint8List>> getAppIcons(
    List<String> packages, {
    String style = 'pixelMono',
    int gridSize = 20,
  }) async {
    if (packages.isEmpty) return const <String, Uint8List>{};
    final result = await _channel.invokeMethod<Map<Object?, Object?>>(
      'getAppIcons',
      <String, Object>{
        'packages': packages,
        'style': style,
        'gridSize': gridSize,
      },
    );
    if (result == null) return const <String, Uint8List>{};
    final icons = <String, Uint8List>{};
    for (final entry in result.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is String && value is Uint8List) {
        icons[key] = value;
      }
    }
    return icons;
  }

  Future<bool> launchApp(String packageName, {String? activityName}) async {
    final launched = await _channel.invokeMethod<bool>(
      'launchApp',
      <String, Object?>{
        'packageName': packageName,
        'activityName': activityName,
      },
    );
    return launched ?? false;
  }

  Future<void> openAppInfo(String packageName) async {
    await _channel.invokeMethod<void>(
      'openAppInfo',
      <String, Object>{'packageName': packageName},
    );
  }

  Future<void> uninstallApp(String packageName) async {
    await _channel.invokeMethod<void>(
      'uninstallApp',
      <String, Object>{'packageName': packageName},
    );
  }

  Future<void> openWallpaperPicker() async {
    await _channel.invokeMethod<void>('openWallpaperPicker');
  }

  Future<void> openHomeSettings() async {
    await _channel.invokeMethod<void>('openHomeSettings');
  }

  Future<bool> expandNotifications() async {
    final result = await _channel.invokeMethod<bool>('expandNotifications');
    return result ?? false;
  }

  Future<void> openClockApp() async {
    await _channel.invokeMethod<void>('openClockApp');
  }

  Future<void> openCalendarApp() async {
    await _channel.invokeMethod<void>('openCalendarApp');
  }

  Future<SystemInfo> getSystemInfo() async {
    final result = await _channel.invokeMethod<Map<Object?, Object?>>(
      'getSystemInfo',
    );
    return SystemInfo.fromMap(result);
  }

  Future<String?> loadPrefs() async {
    return _channel.invokeMethod<String>('loadPrefs');
  }

  Future<void> savePrefs(String json) async {
    await _channel.invokeMethod<void>('savePrefs', <String, Object>{
      'json': json,
    });
  }
}
