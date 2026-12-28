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
  final canMoveDockLeft = isDock && controller.canMoveInDock(app.packageName, -1);
  final canMoveDockRight = isDock && controller.canMoveInDock(app.packageName, 1);
  final canMoveHomeLeft = isHome && controller.canMoveOnHome(app.packageName, -1);
  final canMoveHomeRight = isHome && controller.canMoveOnHome(app.packageName, 1);
  final launchCount = controller.launchCountFor(app.packageName);
  final displayName = controller.displayLabelFor(app);
  final settings = controller.settings;
  final strings = controller.strings;
  final isTr = settings.locale == AppLocale.tr;
  final metaParts = <String>[
    OmonTheme.upper(
      app.isSystemApp ? strings.systemAppTag : strings.userAppTag,
      turkish: isTr,
    ),
    if (launchCount > 0) strings.openedCount(launchCount),
  ];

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
                    label: displayName,
                    iconListenable: controller.iconListenableFor(
                      app.packageName,
                    ),
                    size: 44,
                    showBorder: settings.showBorders,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          OmonTheme.upper(displayName, turkish: isTr),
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
                        const SizedBox(height: 3),
                        Text(
                          metaParts.join(' // '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: colorScheme.onSurface),
            if (isDock && (canMoveDockLeft || canMoveDockRight))
              _ReorderRow(
                label: OmonTheme.upper(strings.pinToDock, turkish: isTr),
                leftLabel: OmonTheme.upper(strings.moveLeft, turkish: isTr),
                rightLabel: OmonTheme.upper(strings.moveRight, turkish: isTr),
                canLeft: canMoveDockLeft,
                canRight: canMoveDockRight,
                onLeft: () {
                  Navigator.of(sheetContext).pop();
                  controller.moveInDock(app.packageName, -1);
                },
                onRight: () {
                  Navigator.of(sheetContext).pop();
                  controller.moveInDock(app.packageName, 1);
                },
              ),
            if (isHome && (canMoveHomeLeft || canMoveHomeRight))
              _ReorderRow(
                label: OmonTheme.upper(strings.pinToHome, turkish: isTr),
                leftLabel: OmonTheme.upper(strings.moveLeft, turkish: isTr),
                rightLabel: OmonTheme.upper(strings.moveRight, turkish: isTr),
                canLeft: canMoveHomeLeft,
                canRight: canMoveHomeRight,
                onLeft: () {
                  Navigator.of(sheetContext).pop();
                  controller.moveOnHome(app.packageName, -1);
                },
                onRight: () {
                  Navigator.of(sheetContext).pop();
                  controller.moveOnHome(app.packageName, 1);
                },
              ),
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
              icon: Icons.edit_sharp,
              label: OmonTheme.upper(strings.renameApp, turkish: isTr),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _showRenameDialog(
                  context: context,
                  controller: controller,
                  app: app,
                );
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
                    content: Text(strings.hiddenSnackbar(displayName)),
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

Future<void> _showRenameDialog({
  required BuildContext context,
  required LauncherController controller,
  required AppEntry app,
}) async {
  final strings = controller.strings;
  final isTr = controller.settings.locale == AppLocale.tr;
  final existing = controller.customLabelFor(app.packageName);
  final textController = TextEditingController(text: existing ?? app.label);

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final colorScheme = Theme.of(dialogContext).colorScheme;
      final textTheme = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        title: Text(
          OmonTheme.upper(strings.renameApp, turkish: isTr),
          style: textTheme.titleMedium,
        ),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLength: 32,
          cursorColor: colorScheme.onSurface,
          cursorRadius: Radius.zero,
          style: textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: strings.customLabelHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(
                color: colorScheme.onSurface,
                width: OmonTheme.borderWidth,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(
                color: colorScheme.outline,
                width: OmonTheme.thinBorderWidth,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(
                color: colorScheme.onSurface,
                width: OmonTheme.borderWidth,
              ),
            ),
          ),
          onSubmitted: (value) {
            controller.setCustomLabel(
              app.packageName,
              value.trim() == app.label ? null : value,
            );
            Navigator.of(dialogContext).pop();
          },
        ),
        actions: <Widget>[
          if (existing != null)
            TextButton(
              onPressed: () {
                controller.setCustomLabel(app.packageName, null);
                Navigator.of(dialogContext).pop();
              },
              child: Text(OmonTheme.upper(strings.resetName, turkish: isTr)),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(OmonTheme.upper(strings.cancel, turkish: isTr)),
          ),
          FilledButton(
            onPressed: () {
              final next = textController.text.trim();
              controller.setCustomLabel(
                app.packageName,
                next == app.label ? null : next,
              );
              Navigator.of(dialogContext).pop();
            },
            child: Text(OmonTheme.upper(strings.save, turkish: isTr)),
          ),
        ],
      );
    },
  );
  textController.dispose();
}

class _ReorderRow extends StatelessWidget {
  const _ReorderRow({
    required this.label,
    required this.leftLabel,
    required this.rightLabel,
    required this.canLeft,
    required this.canRight,
    required this.onLeft,
    required this.onRight,
  });

  final String label;
  final String leftLabel;
  final String rightLabel;
  final bool canLeft;
  final bool canRight;
  final VoidCallback onLeft;
  final VoidCallback onRight;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant, width: 1),
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.zero,
              onTap: canLeft ? onLeft : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.arrow_back_sharp,
                      size: 18,
                      color: canLeft
                          ? colorScheme.onSurface
                          : colorScheme.outline,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        leftLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: canLeft
                              ? colorScheme.onSurface
                              : colorScheme.outline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(width: 1, height: 44, color: colorScheme.outlineVariant),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.zero,
              onTap: canRight ? onRight : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        rightLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: canRight
                              ? colorScheme.onSurface
                              : colorScheme.outline,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_sharp,
                      size: 18,
                      color: canRight
                          ? colorScheme.onSurface
                          : colorScheme.outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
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
