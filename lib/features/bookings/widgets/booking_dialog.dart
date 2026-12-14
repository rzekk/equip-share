import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/equipment_thumb.dart';
import '../../../core/widgets/loading_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../data/models/booking.dart';
import '../../../data/models/equipment.dart';
import '../../../state/bookings_notifier.dart';

/// Діалог «Reserve Equipment» (створення бронювання) і «Edit Time» (зміна часу).
/// Доступність слота перераховується одразу після кожної зміни вибору.
class BookingDialog extends StatefulWidget {
  const BookingDialog._({
    required this.equipmentId,
    required this.title,
    required this.location,
    required this.category,
    this.photoUrl,
    this.status,
    this.existing,
  });

  final String equipmentId;
  final String title;
  final String location;
  final String category;
  final String? photoUrl;
  final EquipmentStatus? status;
  final Booking? existing;

  static Future<void> showForEquipment(BuildContext context, Equipment e) {
    return showDialog<void>(
      context: context,
      builder: (_) => BookingDialog._(
        equipmentId: e.id,
        title: e.title,
        location: e.location,
        category: e.category,
        photoUrl: e.photoUrl,
        status: e.status,
      ),
    );
  }

  static Future<void> showEdit(BuildContext context, Booking b) {
    return showDialog<void>(
      context: context,
      builder: (_) => BookingDialog._(
        equipmentId: b.equipmentId,
        title: b.equipmentTitle,
        location: b.location,
        category: b.category,
        existing: b,
      ),
    );
  }

  @override
  State<BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<BookingDialog> {
  static const int _firstMinute = 8 * 60; // 08:00
  static const int _lastMinute = 20 * 60; // 20:00
  static const int _step = 30;

  late DateTime _day;
  late DateTime _weekStart;
  late int _startMin;
  late int _endMin;
  final TextEditingController _notes = TextEditingController();
  bool _saving = false;
  String? _submitError;

  static int _snap(int minutes) {
    final clamped = minutes.clamp(_firstMinute, _lastMinute);
    return ((clamped / _step).round()) * _step;
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final existing = widget.existing;
    if (existing != null) {
      _day = dayOnly(existing.start);
      _startMin = math.min(_snap(existing.start.hour * 60 + existing.start.minute), _lastMinute - _step);
      _endMin = _snap(existing.end.hour * 60 + existing.end.minute);
      if (_endMin <= _startMin) _endMin = _startMin + _step;
      _notes.text = existing.notes;
    } else {
      // Якщо робочий день уже закінчився, пропонуємо завтрашній.
      _day = now.hour >= 18 ? dayOnly(now).add(const Duration(days: 1)) : dayOnly(now);
      final isToday = _day == dayOnly(now);
      // Сьогодні пропонуємо найближчий вільний півгодинний слот, інакше — 09:30.
      final nextSlot = _snap(((now.hour * 60 + now.minute) ~/ _step + 1) * _step);
      _startMin = isToday ? math.min(math.max(nextSlot, _firstMinute), _lastMinute - 2 * _step) : 9 * 60 + 30;
      _endMin = math.min(_startMin + 120, _lastMinute);
    }
    _weekStart = startOfWeek(_day);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  DateTime _at(int minutes) =>
      DateTime(_day.year, _day.month, _day.day, minutes ~/ 60, minutes % 60);

  List<int> get _startOptions =>
      [for (var m = _firstMinute; m <= _lastMinute - _step; m += _step) m];

  List<int> get _endOptions =>
      [for (var m = _startMin + _step; m <= _lastMinute; m += _step) m];

  void _changeStart(int value) {
    setState(() {
      _startMin = value;
      if (_endMin <= value) _endMin = math.min(value + 60, _lastMinute);
      _submitError = null;
    });
  }

  Future<void> _submit() async {
    final notifier = context.read<BookingsNotifier>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final existing = widget.existing;
    setState(() {
      _saving = true;
      _submitError = null;
    });
    final error = existing == null
        ? await notifier.create(
            equipmentId: widget.equipmentId,
            equipmentTitle: widget.title,
            location: widget.location,
            category: widget.category,
            start: _at(_startMin),
            end: _at(_endMin),
            notes: _notes.text,
          )
        : await notifier.reschedule(
            existing.id,
            start: _at(_startMin),
            end: _at(_endMin),
            notes: _notes.text,
          );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _submitError = error;
      });
      return;
    }
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(existing == null
            ? 'Бронювання «${widget.title}» створено.'
            : 'Час бронювання змінено.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<BookingsNotifier>();
    final existing = widget.existing;
    final start = _at(_startMin);
    final end = _at(_endMin);
    final slotError = notifier.validateSlot(
      equipmentId: widget.equipmentId,
      start: start,
      end: end,
      excludeId: existing?.id,
    );
    final needsApproval = end.difference(start) > BookingsNotifier.approvalThreshold;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(existing == null ? 'Reserve Equipment' : 'Edit Booking Time',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 20)),
                        const SizedBox(height: 2),
                        Text('Choose a date and time for your session.',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.normal),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    EquipmentThumb(category: widget.category, size: 44, photoUrl: widget.photoUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                          Text(widget.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    if (widget.status != null) StatusBadge.equipment(widget.status!),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.normal),
              const Text('Date', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: AppSpacing.small),
              _WeekStrip(
                weekStart: _weekStart,
                selected: _day,
                onSelect: (d) => setState(() {
                  _day = d;
                  _submitError = null;
                }),
                onWeekChanged: (w) => setState(() => _weekStart = w),
              ),
              const SizedBox(height: AppSpacing.normal),
              Row(
                children: [
                  Expanded(
                    child: AppDropdown<int>(
                      label: 'Start time',
                      value: _startMin,
                      items: _startOptions,
                      labelOf: Fmt.minutes,
                      onChanged: _saving ? null : _changeStart,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.normal),
                  Expanded(
                    child: AppDropdown<int>(
                      label: 'End time',
                      value: _endMin,
                      items: _endOptions,
                      labelOf: Fmt.minutes,
                      onChanged: _saving
                          ? null
                          : (v) => setState(() {
                                _endMin = v;
                                _submitError = null;
                              }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.normal),
              AppTextField(
                label: 'Notes / purpose',
                controller: _notes,
                maxLines: 3,
                hint: 'Describe how you will use the equipment',
              ),
              const SizedBox(height: AppSpacing.normal),
              if (slotError == null)
                StatusBanner(
                  kind: BannerKind.success,
                  message: 'Slot is available — ${Fmt.dateWithWeekday(start)}, '
                      '${Fmt.timeRange(start, end)} · ${Fmt.duration(end.difference(start))}',
                )
              else
                StatusBanner(message: slotError),
              if (needsApproval && slotError == null) ...[
                const SizedBox(height: AppSpacing.small),
                const Text(
                  'Бронювання довше за 2 години потребують погодження (Pending Approval).',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
              if (_submitError != null) ...[
                const SizedBox(height: AppSpacing.small),
                StatusBanner(message: _submitError!),
              ],
              const SizedBox(height: AppSpacing.medium),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: AppSpacing.small),
                  LoadingButton(
                    label: existing == null ? 'Confirm Reservation' : 'Save Changes',
                    isLoading: _saving,
                    onPressed: slotError == null ? _submit : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Тижневий календар (пн–нд): вибір одного дня, перемикання тижнів.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.weekStart,
    required this.selected,
    required this.onSelect,
    required this.onWeekChanged,
  });

  final DateTime weekStart;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onWeekChanged;

  @override
  Widget build(BuildContext context) {
    final today = dayOnly(DateTime.now());
    final canGoBack = weekStart.isAfter(startOfWeek(today));
    final days = [for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i))];
    // Кінець тижня (неділя) визначає місяць у заголовку, якщо тиждень «перетинає» межу.
    final monthRef = days[3];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous week',
                visualDensity: VisualDensity.compact,
                onPressed: canGoBack
                    ? () => onWeekChanged(weekStart.subtract(const Duration(days: 7)))
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${Fmt.months[monthRef.month - 1]} ${monthRef.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Next week',
                visualDensity: VisualDensity.compact,
                onPressed: () => onWeekChanged(weekStart.add(const Duration(days: 7))),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _DayCell(
                    label: Fmt.weekdaysShort[i],
                    day: days[i],
                    selected: dayOnly(days[i]) == dayOnly(selected),
                    disabled: days[i].isBefore(today),
                    onTap: () => onSelect(days[i]),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.label,
    required this.day,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final String label;
  final DateTime day;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = disabled
        ? AppColors.textHint
        : (selected ? Colors.white : AppColors.text);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: disabled ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
            const SizedBox(height: 4),
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text('${day.day}', style: TextStyle(fontSize: 13, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
