import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';

/// Reusable senior-friendly vertical wheel time picker (SU-04, SU-05, SE-01).
///
/// Displays three independently scrollable columns (12-hour, minute, AM/PM)
/// around a centered rounded highlight row with gradual opacity fade above
/// and below the selected values. Pure wheel selection (no text input) avoids
/// invalid entries and soft-keyboard layout issues.
class AlalayTimePicker extends StatefulWidget {
  const AlalayTimePicker({
    super.key,
    required this.initialTime,
    required this.onChanged,
    this.title = StringsFil.timePickerTitle,
  });

  final TimeOfDay initialTime;
  final ValueChanged<TimeOfDay> onChanged;

  /// Centered heading shown above the wheel. Pass `null` to omit.
  final String? title;

  @override
  State<AlalayTimePicker> createState() => _AlalayTimePickerState();
}

class _AlalayTimePickerState extends State<AlalayTimePicker> {
  static const int _hourCount = 12;
  static const int _minuteCount = 60;

  late int _hour12;
  late int _minute;
  late bool _isPm;

  late final FixedExtentScrollController _hourCtrl;
  late final FixedExtentScrollController _minuteCtrl;
  late final FixedExtentScrollController _periodCtrl;

  @override
  void initState() {
    super.initState();
    _isPm = widget.initialTime.hour >= 12;
    final h = widget.initialTime.hour % 12;
    _hour12 = h == 0 ? 12 : h;
    _minute = widget.initialTime.minute;

    _hourCtrl = FixedExtentScrollController(initialItem: _hour12 - 1);
    _minuteCtrl = FixedExtentScrollController(initialItem: _minute);
    _periodCtrl = FixedExtentScrollController(initialItem: _isPm ? 1 : 0);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    _periodCtrl.dispose();
    super.dispose();
  }

  TimeOfDay get _currentTime =>
      TimeOfDay(hour: (_hour12 % 12) + (_isPm ? 12 : 0), minute: _minute);

  void _emitChange() {
    HapticFeedback.selectionClick();
    widget.onChanged(_currentTime);
  }

  void _onHourChanged(int rawIndex) {
    final normalized = rawIndex % _hourCount;
    final next = normalized + 1;
    if (next == _hour12) return;
    setState(() => _hour12 = next);
    _emitChange();
  }

  void _onMinuteChanged(int rawIndex) {
    final next = rawIndex % _minuteCount;
    if (next == _minute) return;
    setState(() => _minute = next);
    _emitChange();
  }

  void _onPeriodChanged(int index) {
    final nextIsPm = index == 1;
    if (nextIsPm == _isPm) return;
    setState(() => _isPm = nextIsPm);
    _emitChange();
  }

  void _scrollTo(FixedExtentScrollController controller, int targetItem) {
    if (!controller.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpToItem(targetItem);
    } else {
      controller.animateToItem(
        targetItem,
        duration: AlalayTheme.motionBase,
        curve: AlalayTheme.motionCurve,
      );
    }
  }

  void _tapLoopingItem({
    required FixedExtentScrollController controller,
    required int currentIndex,
    required int tappedIndex,
    required int count,
  }) {
    final delta = _shortestDelta(currentIndex, tappedIndex, count);
    if (delta == 0) return;
    _scrollTo(controller, controller.selectedItem + delta);
  }

  void _stepLooping(FixedExtentScrollController controller, int delta) {
    if (!controller.hasClients) return;
    _scrollTo(controller, controller.selectedItem + delta);
  }

  void _selectPeriod(int index) {
    if (index < 0 || index > 1) return;
    _scrollTo(_periodCtrl, index);
  }

  static int _shortestDelta(int fromIndex, int toIndex, int count) {
    final raw = (toIndex - fromIndex) % count;
    return raw > count ~/ 2 ? raw - count : raw;
  }

  static int _circularDistance(int a, int b, int count) {
    final diff = (a - b).abs() % count;
    return diff > count ~/ 2 ? count - diff : diff;
  }

  double _opacityForDistance(int distance) => switch (distance) {
    0 => 1.0,
    1 => AlalayTheme.timePickerFadeNear,
    2 => AlalayTheme.timePickerFadeMid,
    _ => AlalayTheme.timePickerFadeFar,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    const itemExtent = AlalayTheme.timePickerItemExtent;
    const wheelHeight = itemExtent * AlalayTheme.timePickerVisibleRows;

    final hourSelectedIndex = _hour12 - 1;
    final periodSelectedIndex = _isPm ? 1 : 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.title != null) ...[
          Text(
            widget.title!,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AlalayTheme.space12),
        ],
        SizedBox(
          height: wheelHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Centered rounded highlight band behind the selected row.
              IgnorePointer(
                child: Container(
                  height: itemExtent,
                  decoration: BoxDecoration(
                    color: colors.pickerHighlight,
                    borderRadius: BorderRadius.circular(
                      AlalayTheme.timePickerRadius,
                    ),
                    border: Border.all(
                      color: colors.outlineSoft,
                      width: AlalayTheme.borderThin,
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 3,
                    child: Semantics(
                      label: StringsFil.timePickerHourLabel,
                      value: '$_hour12',
                      increasedValue: '${(_hour12 % _hourCount) + 1}',
                      decreasedValue: '${((_hour12 - 2) % _hourCount) + 1}',
                      onIncrease: () => _stepLooping(_hourCtrl, 1),
                      onDecrease: () => _stepLooping(_hourCtrl, -1),
                      child: ExcludeSemantics(
                        child: _WheelColumn(
                          key: const Key('time_picker_hour_wheel'),
                          controller: _hourCtrl,
                          itemExtent: itemExtent,
                          looping: true,
                          onSelectedItemChanged: _onHourChanged,
                          children: [
                            for (var i = 0; i < _hourCount; i++)
                              _WheelItem(
                                label: '${i + 1}',
                                selected: i == hourSelectedIndex,
                                opacity: _opacityForDistance(
                                  _circularDistance(
                                    i,
                                    hourSelectedIndex,
                                    _hourCount,
                                  ),
                                ),
                                selectedFontSize:
                                    AlalayTheme.timePickerSelectedText,
                                unselectedFontSize:
                                    AlalayTheme.timePickerUnselectedText,
                                onTap: () => _tapLoopingItem(
                                  controller: _hourCtrl,
                                  currentIndex: hourSelectedIndex,
                                  tappedIndex: i,
                                  count: _hourCount,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ExcludeSemantics(
                    child: SizedBox(
                      width: AlalayTheme.space20,
                      height: itemExtent,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            ':',
                            style: text.headlineMedium?.copyWith(
                              fontSize: AlalayTheme.timePickerSelectedText,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Semantics(
                      label: StringsFil.timePickerMinuteLabel,
                      value: _minute.toString().padLeft(2, '0'),
                      increasedValue: ((_minute + 1) % _minuteCount)
                          .toString()
                          .padLeft(2, '0'),
                      decreasedValue: ((_minute - 1) % _minuteCount)
                          .toString()
                          .padLeft(2, '0'),
                      onIncrease: () => _stepLooping(_minuteCtrl, 1),
                      onDecrease: () => _stepLooping(_minuteCtrl, -1),
                      child: ExcludeSemantics(
                        child: _WheelColumn(
                          key: const Key('time_picker_minute_wheel'),
                          controller: _minuteCtrl,
                          itemExtent: itemExtent,
                          looping: true,
                          onSelectedItemChanged: _onMinuteChanged,
                          children: [
                            for (var i = 0; i < _minuteCount; i++)
                              _WheelItem(
                                label: i.toString().padLeft(2, '0'),
                                selected: i == _minute,
                                opacity: _opacityForDistance(
                                  _circularDistance(i, _minute, _minuteCount),
                                ),
                                selectedFontSize:
                                    AlalayTheme.timePickerSelectedText,
                                unselectedFontSize:
                                    AlalayTheme.timePickerUnselectedText,
                                onTap: () => _tapLoopingItem(
                                  controller: _minuteCtrl,
                                  currentIndex: _minute,
                                  tappedIndex: i,
                                  count: _minuteCount,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AlalayTheme.space8),
                  Expanded(
                    flex: 3,
                    child: Semantics(
                      label: StringsFil.timePickerPeriodLabel,
                      value: _isPm
                          ? StringsFil.timePickerPm
                          : StringsFil.timePickerAm,
                      increasedValue: _isPm ? null : StringsFil.timePickerPm,
                      decreasedValue: _isPm ? StringsFil.timePickerAm : null,
                      onIncrease: _isPm ? null : () => _selectPeriod(1),
                      onDecrease: _isPm ? () => _selectPeriod(0) : null,
                      child: ExcludeSemantics(
                        child: _WheelColumn(
                          key: const Key('time_picker_period_wheel'),
                          controller: _periodCtrl,
                          itemExtent: itemExtent,
                          looping: false,
                          onSelectedItemChanged: _onPeriodChanged,
                          children: [
                            _WheelItem(
                              label: StringsFil.timePickerAmShort,
                              selected: periodSelectedIndex == 0,
                              opacity: _opacityForDistance(
                                periodSelectedIndex == 0 ? 0 : 1,
                              ),
                              selectedFontSize:
                                  AlalayTheme.timePickerPeriodText,
                              unselectedFontSize:
                                  AlalayTheme.timePickerPeriodUnselectedText,
                              onTap: () => _selectPeriod(0),
                            ),
                            _WheelItem(
                              label: StringsFil.timePickerPmShort,
                              selected: periodSelectedIndex == 1,
                              opacity: _opacityForDistance(
                                periodSelectedIndex == 1 ? 0 : 1,
                              ),
                              selectedFontSize:
                                  AlalayTheme.timePickerPeriodText,
                              unselectedFontSize:
                                  AlalayTheme.timePickerPeriodUnselectedText,
                              onTap: () => _selectPeriod(1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WheelColumn extends StatelessWidget {
  const _WheelColumn({
    super.key,
    required this.controller,
    required this.itemExtent,
    required this.looping,
    required this.onSelectedItemChanged,
    required this.children,
  });

  final FixedExtentScrollController controller;
  final double itemExtent;
  final bool looping;
  final ValueChanged<int> onSelectedItemChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final delegate = looping
        ? ListWheelChildLoopingListDelegate(children: children)
        : ListWheelChildListDelegate(children: children);

    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: itemExtent,
      physics: const FixedExtentScrollPhysics(),
      diameterRatio: AlalayTheme.timePickerDiameterRatio,
      squeeze: AlalayTheme.timePickerSqueeze,
      onSelectedItemChanged: onSelectedItemChanged,
      childDelegate: delegate,
    );
  }
}

class _WheelItem extends StatelessWidget {
  const _WheelItem({
    required this.label,
    required this.selected,
    required this.opacity,
    required this.selectedFontSize,
    required this.unselectedFontSize,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double opacity;
  final double selectedFontSize;
  final double unselectedFontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final baseStyle = Theme.of(context).textTheme.headlineMedium;
    final color = selected
        ? colors.ink
        : colors.inkMuted.withValues(alpha: opacity);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AlalayTheme.space4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: baseStyle?.copyWith(
                fontSize: selected ? selectedFontSize : unselectedFontSize,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: color,
                height: 1.0,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
