import 'package:material_ui/material_ui.dart';

import '../models/app_entry.dart';
import '../models/launcher_settings.dart';
import '../state/launcher_controller.dart';
import '../theme/omon_theme.dart';
import 'app_icon_tile.dart';

/// Sharp-edged monochrome action sheet for an individual app.
Future<void> showAppActionSheet({
  required BuildContext context,
  required LauncherController controller,
  required AppEntry app,
}) {
  final isDock = controller.isPinnedToDock(app.packageName);
  final isHome = controller.isPinnedToHome(app.packageName);
  final settings = controller.settings;
  final strings = controller.strings;
  final isTr = settings.locale == AppLocale.tr;

  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    builder: (sheetContext) {
      final colorScheme = Theme.of(sheetContext).colorScheme;
      final textTheme = Theme.of(sheetContext).textTheme;

      return Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.zero,
          border: Border(
            top: BorderSide(
              color: colorScheme.onSurface,
              width: OmonTheme.borderWidth,
            ),
          ),
        ),
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Row(
                children: <Widget>[
                  SharpAppIcon(
                    label: app.label,
                    iconListenable: controller.iconListenableFor(
                      app.packageName,
                    ),
                    size: 44,
                    monochrome: settings.monochromeIcons,
                    showBorder: true,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          OmonTheme.upper(app.label, turkish: isTr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          app.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: colorScheme.onSurface),
            _BrutalistSheetAction(
              icon: isDock ? Icons.push_pin_sharp : Icons.push_pin_outlined,
              label: OmonTheme.upper(
                isDock ? strings.unpinFromDock : strings.pinToDock,
                turkish: isTr,
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                controller.togglePinToDock(app.packageName);
              },
            ),
            _BrutalistSheetAction(
              icon: isHome ? Icons.home_sharp : Icons.home_outlined,
              label: OmonTheme.upper(
                isHome ? strings.unpinFromHome : strings.pinToHome,
                turkish: isTr,
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                controller.togglePinToHome(app.packageName);
              },
            ),
            _BrutalistSheetAction(
              icon: Icons.visibility_off_sharp,
              label: OmonTheme.upper(strings.hideApp, turkish: isTr),
              onTap: () {
                Navigator.of(sheetContext).pop();
                controller.toggleHiddenApp(app.packageName);
                final messenger = ScaffoldMessenger.maybeOf(context);
                messenger?.hideCurrentSnackBar();
                messenger?.showSnackBar(
                  SnackBar(
                    content: Text(strings.hiddenSnackbar(app.label)),
                    action: SnackBarAction(
                      label: OmonTheme.upper(strings.undo, turkish: isTr),
                      onPressed: () {
                        controller.toggleHiddenApp(app.packageName);
                      },
                    ),
                  ),
                );
              },
            ),
            _BrutalistSheetAction(
              icon: Icons.info_outline_sharp,
              label: OmonTheme.upper(strings.appInfo, turkish: isTr),
              onTap: () {
                Navigator.of(sheetContext).pop();
                controller.openAppInfo(app.packageName);
              },
            ),
            if (!app.isSystemApp)
              _BrutalistSheetAction(
                icon: Icons.delete_outline_sharp,
                label: OmonTheme.upper(strings.uninstall, turkish: isTr),
                foreground: colorScheme.error,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  controller.uninstallApp(app.packageName);
                },
              ),
          ],
        ),
      );
    },
  );
}

class _BrutalistSheetAction extends StatelessWidget {
  const _BrutalistSheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.foreground,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fg = foreground ?? colorScheme.onSurface;
    return InkWell(
      borderRadius: BorderRadius.zero,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colorScheme.outlineVariant, width: 1),
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
