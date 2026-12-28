import '../models/launcher_settings.dart';

/// Zero-dependency localization catalog for Omon Launcher.
/// English ([AppLocale.en]) is the primary default; Turkish ([AppLocale.tr]) is fully supported.
class AppStrings {
  const AppStrings._(this.locale);

  final AppLocale locale;

  static const AppStrings _en = AppStrings._(AppLocale.en);
  static const AppStrings _tr = AppStrings._(AppLocale.tr);

  static AppStrings of(AppLocale locale) {
    return switch (locale) {
      AppLocale.en => _en,
      AppLocale.tr => _tr,
    };
  }

  bool get _isTr => locale == AppLocale.tr;

  static const List<String> _enWeekdays = <String>[
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

  static const List<String> _enMonths = <String>[
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  static const List<String> _trWeekdays = <String>[
    'PZT',
    'SAL',
    'ÇAR',
    'PER',
    'CUM',
    'CMT',
    'PAZ',
  ];

  static const List<String> _trMonths = <String>[
    'OCA',
    'ŞUB',
    'MAR',
    'NİS',
    'MAY',
    'HAZ',
    'TEM',
    'AĞU',
    'EYL',
    'EKİ',
    'KAS',
    'ARA',
  ];

  /// Formats [dt] in uppercase brutalist form (e.g. `SAT, DEC 19` / `CMT, 19 ARA`).
  String formatDate(DateTime dt) {
    if (_isTr) {
      final weekday = _trWeekdays[dt.weekday - 1];
      final month = _trMonths[dt.month - 1];
      return '$weekday, ${dt.day} $month';
    }
    final weekday = _enWeekdays[dt.weekday - 1];
    final month = _enMonths[dt.month - 1];
    return '$weekday, $month ${dt.day}';
  }

  // Core UI & Drawer
  String get appTitle => 'Omon Launcher';
  String get searchApps => _isTr ? 'Uygulama ara' : 'Search apps';
  String get allApps => _isTr ? 'Tüm uygulamalar' : 'All apps';
  String get frequentApps => _isTr ? 'Sık kullanılanlar' : 'Frequent apps';
  String get noAppsToShow =>
      _isTr ? 'Gösterilecek uygulama yok' : 'No apps to show';
  String get noAppsMatch =>
      _isTr ? 'Eşleşen uygulama bulunamadı' : 'No matching apps';
  String get hiddenAppsHint => _isTr
      ? 'Gizlenen uygulamaları Ayarlar altından geri getirebilirsiniz.'
      : 'Restore hidden apps anytime from Settings.';
  String get clearSearch => _isTr ? 'Aramayı temizle' : 'Clear search';
  String get loadErrorTitle =>
      _isTr ? 'Uygulamalar yüklenemedi' : 'Failed to load apps';
  String get retry => _isTr ? 'Tekrar dene' : 'Retry';
  String get clear => _isTr ? 'Temizle' : 'Clear';
  String get settings => _isTr ? 'Ayarlar' : 'Settings';

  // Quick shortcuts & default launcher
  String get wallpaperAndStyle =>
      _isTr ? 'Duvar kağıdı ve stil' : 'Wallpaper & style';
  String get defaultLauncherSettings =>
      _isTr ? 'Varsayılan başlatıcı' : 'Default launcher';
  String get setAsDefaultLauncher =>
      _isTr ? 'Varsayılan başlatıcı yap' : 'Set as default launcher';
  String get defaultLauncherActive =>
      _isTr ? 'Varsayılan başlatıcı etkin' : 'Default launcher active';
  String get defaultLauncherSubtitleActive => _isTr
      ? 'Omon şu anda ana ekran başlatıcınız.'
      : 'Omon is your active home screen.';
  String get defaultLauncherSubtitleInactive => _isTr
      ? 'Ana ekran tuşu için Omon’u varsayılan olarak seçin.'
      : 'Choose Omon for the Home button.';
  String get change => _isTr ? 'Değiştir' : 'Change';
  String get select => _isTr ? 'Seç' : 'Select';

  // App action sheet
  String get pinToDock => _isTr ? 'Alt çubuğa sabitle' : 'Pin to dock';
  String get unpinFromDock => _isTr ? 'Alt çubuktan kaldır' : 'Unpin from dock';
  String get pinToHome => _isTr ? 'Ana ekrana ekle' : 'Pin to home';
  String get unpinFromHome => _isTr ? 'Ana ekrandan kaldır' : 'Unpin from home';
  String get moveLeft => _isTr ? 'Sola taşı' : 'Move left';
  String get moveRight => _isTr ? 'Sağa taşı' : 'Move right';
  String get renameApp => _isTr ? 'Yeniden adlandır' : 'Rename app';
  String get customLabelHint =>
      _isTr ? 'Özel uygulama adı' : 'Custom display name';
  String get resetName => _isTr ? 'Varsayılan' : 'Default';
  String get save => _isTr ? 'Kaydet' : 'Save';
  String get cancel => _isTr ? 'İptal' : 'Cancel';
  String get hideApp => _isTr ? 'Uygulamayı gizle' : 'Hide app';
  String get appInfo => _isTr ? 'Uygulama bilgisi' : 'App info';
  String get uninstall => _isTr ? 'Kaldır' : 'Uninstall';
  String openedCount(int count) =>
      _isTr ? '$count kez açıldı' : 'Opened ${count}x';
  String get systemAppTag => _isTr ? 'Sistem' : 'System';
  String get userAppTag => _isTr ? 'Kullanıcı' : 'User';
  String hiddenSnackbar(String name) =>
      _isTr ? '$name gizlendi' : '$name hidden';
  String get undo => _isTr ? 'Geri al' : 'Undo';

  // Settings: Language
  String get sectionLanguage => _isTr ? 'Dil' : 'Language';
  String get languageLabel => _isTr ? 'Uygulama dili' : 'App language';
  String get english => 'English';
  String get turkish => 'Türkçe';

  // Settings: Appearance
  String get sectionAppearance => _isTr ? 'Görünüm' : 'Appearance';
  String get themeMode => _isTr ? 'Tema' : 'Theme';
  String get themeSystem => _isTr ? 'Sistem' : 'System';
  String get themeLight => _isTr ? 'Açık' : 'Light';
  String get themeDark => _isTr ? 'Koyu' : 'Dark';
  String get solidCanvasTitle => _isTr ? 'Düz zemin' : 'Solid canvas';
  String get solidCanvasSubtitle => _isTr
      ? 'Duvar kağıdı yerine saf siyah/beyaz arka plan kullan'
      : 'Use pure monochrome black/white instead of wallpaper';
  String get wallpaperDimTitle =>
      _isTr ? 'Duvar kağıdı karartma' : 'Wallpaper dim';
  String get iconStyleTitle => _isTr ? 'Simge stili' : 'Icon style';
  String get iconStylePixelMono => _isTr ? 'Piksel S/B' : 'Pixel B&W';
  String get iconStylePixelColor => _isTr ? 'Piksel Renkli' : 'Pixel Color';
  String get iconStyleOriginal => _isTr ? 'Orijinal' : 'Original';
  String get pixelGridTitle => _isTr ? 'Piksel çözünürlüğü' : 'Pixel grid';
  String get monochromeIconsTitle =>
      _isTr ? 'Monokrom simgeler' : 'Monochrome icons';
  String get monochromeIconsSubtitle => _isTr
      ? 'Tüm uygulama simgelerini siyah-beyaz göster'
      : 'Render all app icons in high-contrast grayscale';
  String get showBordersTitle => _isTr ? 'Keskin çerçeveler' : 'Crisp borders';
  String get showBordersSubtitle => _isTr
      ? 'Simgeler, arama ve alt çubuk etrafında ince çizgi göster'
      : 'Draw sharp monochrome outlines on icons and bars';
  String get wallpaperPickerTitle => _isTr ? 'Duvar kağıdı' : 'Wallpaper';
  String get wallpaperPickerSubtitle =>
      _isTr ? 'Sistem duvar kağıdı seçicisini aç' : 'Open system wallpaper picker';

  // Settings: Home & Gestures
  String get sectionHomeAndGestures =>
      _isTr ? 'Ana Ekran ve Hareketler' : 'Home & Gestures';
  String get atAGlanceTitle => _isTr ? 'Saat ve tarih başlığı' : 'At a Glance';
  String get atAGlanceSubtitle =>
      _isTr ? 'Üst kısımda saat, tarih ve pil göster' : 'Show clock, date, and battery on home';
  String get clock24hTitle => _isTr ? '24 saat biçimi' : '24-hour clock';
  String get showBatteryTitle => _isTr ? 'Pil yüzdesi' : 'Show battery';
  String get systemStatsTitle =>
      _isTr ? 'Sistem bilgisi (RAM/Depolama)' : 'System telemetry (RAM/ROM)';
  String get systemStatsSubtitle => _isTr
      ? 'Üst başlıkta boş RAM ve depolama göster'
      : 'Show free memory and storage under the clock';
  String get quickNoteTitle => _isTr ? 'Ana ekran notu' : 'Home focus note';
  String get quickNoteSubtitle => _isTr
      ? 'Üstte düzenlenebilir kısa hatırlatma kutusu göster'
      : 'Show an editable minimalist note under the clock';
  String get quickNotePlaceholder =>
      _isTr ? 'Not eklemek için dokun...' : 'Tap to add a note...';
  String get quickNoteEditTitle => _isTr ? 'Ana ekran notu' : 'Focus note';
  String get searchBarTitle => _isTr ? 'Arama çubuğu' : 'Search bar';
  String get searchBarSubtitle =>
      _isTr ? 'Ana ekranda hızlı arama kutusu göster' : 'Show quick search box on home';
  String get homeLabelsTitle =>
      _isTr ? 'Ana ekran etiketleri' : 'Home app labels';
  String get showDockTitle => _isTr ? 'Alt çubuğu göster' : 'Show dock';
  String get dockSlotsTitle => _isTr ? 'Alt çubuk yuvası' : 'Dock slots';
  String get doubleTapTitle => _isTr ? 'Çift dokunma' : 'Double-tap action';
  String get swipeDownTitle => _isTr ? 'Aşağı kaydırma' : 'Swipe-down action';
  String get gestureNone => _isTr ? 'Kapalı' : 'None';
  String get gestureNotifications => _isTr ? 'Bildirimler' : 'Notifications';
  String get gestureSearch => _isTr ? 'Arama' : 'Search';
  String get gestureSettings => _isTr ? 'Ayarlar' : 'Settings';

  // Settings: App Drawer
  String get sectionDrawer => _isTr ? 'Uygulama Çekmecesi' : 'App Drawer';
  String get drawerLayoutTitle => _isTr ? 'Görünüm düzeni' : 'Layout mode';
  String get layoutGrid => _isTr ? 'Izgara' : 'Grid';
  String get layoutList => _isTr ? 'Liste' : 'List';
  String get drawerSortTitle => _isTr ? 'Sıralama' : 'Sort order';
  String get sortAlpha => 'A–Z';
  String get sortMostUsed => _isTr ? 'Sık' : 'Used';
  String get sortNewest => _isTr ? 'Yeni' : 'New';
  String get drawerColumnsTitle => _isTr ? 'Izgara sütunu' : 'Grid columns';
  String get iconSizeTitle => _isTr ? 'Simge boyutu' : 'Icon size';
  String get sizeCompact => _isTr ? 'Küçük' : 'Compact';
  String get sizeMedium => _isTr ? 'Orta' : 'Medium';
  String get sizeLarge => _isTr ? 'Büyük' : 'Large';
  String get drawerLabelsTitle =>
      _isTr ? 'Çekmece etiketleri' : 'Drawer app labels';
  String get recentAppsTitle =>
      _isTr ? 'Sık kullanılanlar şeridi' : 'Frequent apps strip';
  String get alphabetIndexTitle => _isTr ? 'A–Z dizin çubuğu' : 'A–Z index rail';
  String get autoFocusSearchTitle =>
      _isTr ? 'Aramayı otomatik odakla' : 'Auto-focus search';

  // Settings: Hidden Apps
  String sectionHiddenApps(int count) =>
      _isTr ? 'Gizli Uygulamalar ($count)' : 'Hidden Apps ($count)';
  String get noHiddenApps =>
      _isTr ? 'Gizlenmiş uygulama yok.' : 'No hidden apps.';
  String get unhide => _isTr ? 'Göster' : 'Unhide';

  // Settings: System & About
  String get sectionSystem => _isTr ? 'Sistem' : 'System';
  String get exportBackupTitle =>
      _isTr ? 'Yedeği kopyala (JSON)' : 'Copy backup (JSON)';
  String get exportBackupSubtitle => _isTr
      ? 'Tüm ayar ve etiketleri panoya kopyala'
      : 'Copy all settings and custom labels to clipboard';
  String get importBackupTitle =>
      _isTr ? 'Yedeği yapıştır (JSON)' : 'Import backup (JSON)';
  String get importBackupSubtitle => _isTr
      ? 'Panodaki JSON yedeğinden ayarları geri yükle'
      : 'Restore settings from JSON in clipboard';
  String get backupCopiedSnackbar =>
      _isTr ? 'Yedek panoya kopyalandı' : 'Backup copied to clipboard';
  String get backupImportedSnackbar =>
      _isTr ? 'Yedek başarıyla yüklendi' : 'Backup restored from clipboard';
  String get backupInvalidSnackbar =>
      _isTr ? 'Geçersiz JSON yedeği' : 'Clipboard does not contain valid JSON';
  String get resetSettingsTitle =>
      _isTr ? 'Ayarları sıfırla' : 'Reset all settings';
  String get resetSettingsSubtitle => _isTr
      ? 'Tüm tercihleri varsayılan değerlere döndür'
      : 'Restore all preferences to defaults';
  String get resetDoneSnackbar => _isTr
      ? 'Ayarlar varsayılan değerlere sıfırlandı'
      : 'Settings reset to defaults';
  String get sectionAbout => _isTr ? 'Hakkında' : 'About';
  String get aboutSubtitle => _isTr
      ? 'MIT Açık Kaynak • v1.0.0 • Reklamsız ve izlemesiz'
      : 'MIT Open Source • v1.0.0 • Zero ads, zero tracking';
}
