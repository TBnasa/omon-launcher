import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';

/// Brutalist monospace clock, date, and battery header.
/// Schedules a single Timer aligned to the exact next minute boundary.
class AtAGlanceHeader extends StatefulWidget {
  const AtAGlanceHeader({
    super.key,
    required this.strings,
    required this.use24HourClock,
    required this.showBattery,
    this.showSystemStats = false,
    this.ramFreeMb = -1,
    this.storageFreeGb = -1.0,
    required this.showBorders,
    required this.solidCanvas,
    required this.useDarkForeground,
    required this.batteryLevel,
    required this.isCharging,
    required this.onTapDate,
    required this.onTapClock,
  });

  final AppStrings strings;
  final bool use24HourClock;
  final bool showBattery;
  final bool showSystemStats;
  final int ramFreeMb;
  final double storageFreeGb;
  final bool showBorders;
  final bool solidCanvas;
  final bool useDarkForeground;
  final int batteryLevel;
  final bool isCharging;
  final VoidCallback onTapDate;
  final VoidCallback onTapClock;

  @override
  State<AtAGlanceHeader> createState() => _AtAGlanceHeaderState();
}

class _AtAGlanceHeaderState extends State<AtAGlanceHeader>
    with WidgetsBindingObserver {
  late DateTime _now;
  Timer? _minuteTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _now = DateTime.now();
    _scheduleNextMinuteTick();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _minuteTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final current = DateTime.now();
      if (current.minute != _now.minute ||
          current.hour != _now.hour ||
          current.day != _now.day) {
        setState(() => _now = current);
      }
      _scheduleNextMinuteTick();
    }
  }

  void _scheduleNextMinuteTick() {
    _minuteTimer?.cancel();
    final now = DateTime.now();
    // Fire right after the exact next minute boundary (zero 1-second polling).
    final remainingMs = ((60 - now.second) * 1000) - now.millisecond + 40;
    final delay = Duration(milliseconds: remainingMs.clamp(100, 61000));
    _minuteTimer = Timer(delay, () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _scheduleNextMinuteTick();
    });
  }

  String _formatTime(DateTime dt) {
    final mm = dt.minute.toString().padLeft(2, '0');
    if (widget.use24HourClock) {
      final hh = dt.hour.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    final isPm = dt.hour >= 12;
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    return '$hh:$mm ${isPm ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.useDarkForeground
        ? const Color(0xFF000000)
        : const Color(0xFFFFFFFF);
    final secondaryFg = fg.withValues(alpha: 0.78);
    final shadows = widget.solidCanvas
        ? null
        : (widget.useDarkForeground
              ? const <Shadow>[
                  Shadow(
                    color: Color(0x40FFFFFF),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ]
              : const <Shadow>[
                  Shadow(
                    color: Color(0x88000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ]);

    final showBatteryReadout = widget.showBattery && widget.batteryLevel >= 0;
    final hasRam = widget.ramFreeMb >= 0;
    final hasStorage = widget.storageFreeGb >= 0;
    final showTelemetry = widget.showSystemStats && (hasRam || hasStorage);
    final telemetryParts = <String>[
      if (hasRam) 'RAM ${(widget.ramFreeMb / 1024).toStringAsFixed(1)}G',
      if (hasStorage) 'ROM ${widget.storageFreeGb.toStringAsFixed(0)}G',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Container(
        decoration: widget.showBorders
            ? BoxDecoration(
                border: Border(
                  left: BorderSide(color: fg, width: 3.0),
                ),
              )
            : null,
        padding: EdgeInsets.only(left: widget.showBorders ? 14 : 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTapClock,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  _formatTime(_now),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: widget.use24HourClock ? 42 : 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    height: 1.04,
                    color: fg,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                    shadows: shadows,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: <Widget>[
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onTapDate,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      widget.strings.formatDate(_now),
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: secondaryFg,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                        shadows: shadows,
                      ),
                    ),
                  ),
                ),
                if (showBatteryReadout) ...<Widget>[
                  Text(
                    '//',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: secondaryFg.withValues(alpha: 0.65),
                      shadows: shadows,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        widget.isCharging
                            ? Icons.bolt_sharp
                            : (widget.batteryLevel <= 20
                                  ? Icons.battery_alert_sharp
                                  : Icons.battery_std_sharp),
                        size: 14,
                        color: secondaryFg,
                        shadows: shadows,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${widget.batteryLevel}%',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: secondaryFg,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                          shadows: shadows,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            if (showTelemetry) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                telemetryParts.join(' // '),
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                  color: secondaryFg.withValues(alpha: 0.72),
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                  shadows: shadows,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
