import 'package:flutter/foundation.dart';

/// Represents an installed launchable Android application.
@immutable
class AppEntry {
  const AppEntry({
    required this.packageName,
    required this.activityName,
    required this.label,
    required this.isSystemApp,
    required this.isAdaptiveIcon,
    required this.firstInstallTime,
  });

  final String packageName;
  final String activityName;
  final String label;
  final bool isSystemApp;
  final bool isAdaptiveIcon;
  final int firstInstallTime;

  factory AppEntry.fromMap(Map<Object?, Object?> map) {
    return AppEntry(
      packageName: (map['packageName'] as String?) ?? '',
      activityName: (map['activityName'] as String?) ?? '',
      label: (map['label'] as String?) ?? '',
      isSystemApp: (map['isSystemApp'] as bool?) ?? false,
      isAdaptiveIcon: (map['isAdaptiveIcon'] as bool?) ?? false,
      firstInstallTime: (map['firstInstallTime'] as int?) ?? 0,
    );
  }

  /// Uppercase index letter for A-Z fast-scrubber rail (supports English & Turkish).
  String get indexLetter {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return '#';
    final first = _toTurkishUpper(trimmed.substring(0, 1));
    if (RegExp(r'^[A-ZÇĞİÖŞÜ]$').hasMatch(first)) {
      return first;
    }
    return '#';
  }

  /// Matches against label or package name with case-insensitive English & Turkish folding.
  bool matchesQuery(String rawQuery, {String? customLabel}) {
    final q = normalizeTurkishSearch(rawQuery);
    if (q.isEmpty) return true;
    final normLabel = normalizeTurkishSearch(label);
    if (normLabel.contains(q)) return true;
    final asciiQuery = foldTurkishToAscii(q);
    final asciiLabel = foldTurkishToAscii(normLabel);
    if (asciiLabel.contains(asciiQuery)) return true;
    if (customLabel != null && customLabel.trim().isNotEmpty) {
      final normCustom = normalizeTurkishSearch(customLabel);
      if (normCustom.contains(q)) return true;
      if (foldTurkishToAscii(normCustom).contains(asciiQuery)) return true;
    }
    return packageName.toLowerCase().contains(asciiQuery);
  }

  /// Computes the A-Z index letter for an arbitrary display label.
  static String indexLetterFor(String displayLabel) {
    final trimmed = displayLabel.trim();
    if (trimmed.isEmpty) return '#';
    final first = _toTurkishUpper(trimmed.substring(0, 1));
    if (RegExp(r'^[A-ZÇĞİÖŞÜ]$').hasMatch(first)) {
      return first;
    }
    return '#';
  }

  static String _toTurkishUpper(String s) {
    return s
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .replaceAll('ğ', 'Ğ')
        .replaceAll('ü', 'Ü')
        .replaceAll('ş', 'Ş')
        .replaceAll('ö', 'Ö')
        .replaceAll('ç', 'Ç')
        .toUpperCase();
  }

  static String normalizeTurkishSearch(String input) {
    return input
        .trim()
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .replaceAll('Ğ', 'ğ')
        .replaceAll('Ü', 'ü')
        .replaceAll('Ş', 'ş')
        .replaceAll('Ö', 'ö')
        .replaceAll('Ç', 'ç')
        .toLowerCase();
  }

  static String foldTurkishToAscii(String input) {
    return input
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }
}

/// Snapshot of device state reported by the native Android bridge.
@immutable
class SystemInfo {
  const SystemInfo({
    this.batteryLevel = -1,
    this.isCharging = false,
    this.accentColorValue,
    this.wallpaperSupportsDarkText = false,
    this.isDefaultLauncher = false,
    this.ramFreeMb = -1,
    this.storageFreeGb = -1.0,
  });

  final int batteryLevel;
  final bool isCharging;
  final int? accentColorValue;
  final bool wallpaperSupportsDarkText;
  final bool isDefaultLauncher;
  final int ramFreeMb;
  final double storageFreeGb;

  factory SystemInfo.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const SystemInfo();
    return SystemInfo(
      batteryLevel: (map['batteryLevel'] as int?) ?? -1,
      isCharging: (map['isCharging'] as bool?) ?? false,
      accentColorValue: map['accentColor'] as int?,
      wallpaperSupportsDarkText:
          (map['wallpaperSupportsDarkText'] as bool?) ?? false,
      isDefaultLauncher: (map['isDefaultLauncher'] as bool?) ?? false,
      ramFreeMb: (map['ramFreeMb'] as num?)?.toInt() ?? -1,
      storageFreeGb: (map['storageFreeGb'] as num?)?.toDouble() ?? -1.0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SystemInfo &&
        other.batteryLevel == batteryLevel &&
        other.isCharging == isCharging &&
        other.accentColorValue == accentColorValue &&
        other.wallpaperSupportsDarkText == wallpaperSupportsDarkText &&
        other.isDefaultLauncher == isDefaultLauncher &&
        other.ramFreeMb == ramFreeMb &&
        (other.storageFreeGb - storageFreeGb).abs() < 0.05;
  }

  @override
  int get hashCode => Object.hash(
    batteryLevel,
    isCharging,
    accentColorValue,
    wallpaperSupportsDarkText,
    isDefaultLauncher,
    ramFreeMb,
    storageFreeGb.round(),
  );
}
