import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/widgets/ui.dart';
import '../data/booking_repository.dart';
import 'schedule_view.dart';

/// Clinic OS → Settings → Location and timings. Owners edit, everyone else reads.
class ScheduleCard extends ConsumerWidget {
  const ScheduleCard({super.key, required this.clinicId, required this.owner});
  final String clinicId;
  final bool owner;
  @override
  Widget build(BuildContext context, WidgetRef ref) => CardBox(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Location and timings', sub: 'Patients see these, and can book inside these hours.'),
        ref
            .watch(clinicScheduleProvider(clinicId))
            .when(
              loading: () => const Skeleton(height: 160),
              error: (e, _) => ErrorView(e, onRetry: () => ref.invalidate(clinicScheduleProvider(clinicId))),
              data: (s) => owner ? _Form(clinicId, s) : ScheduleView(s),
            ),
      ],
    ),
  );
}

final _times = {
  for (var m = 7 * 60; m <= 22 * 60; m += 30)
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}': fmtTime(
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}',
    ),
};

class _Form extends ConsumerStatefulWidget {
  const _Form(this.clinicId, this.initial);
  final String clinicId;
  final ClinicSchedule initial;
  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _address = TextEditingController(text: widget.initial.address);
  late final _area = TextEditingController(text: widget.initial.area);
  late final _city = TextEditingController(text: widget.initial.city);
  late final _pin = TextEditingController(text: widget.initial.pincode);
  late final Map<int, List<String>?> _hours = {
    for (final e in widget.initial.hours.entries) e.key: e.value == null ? null : [...e.value!],
  };
  String? _error;

  @override
  void dispose() {
    for (final c in [_address, _area, _city, _pin]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    try {
      await ref.read(bookingRepoProvider).saveSchedule(widget.clinicId, {
        'address': _address.text.trim(),
        'area': _area.text.trim(),
        'city': _city.text.trim(),
        'pincode': _pin.text.trim(),
        'hours': {for (final e in _hours.entries) '${e.key}': e.value},
      });
      if (mounted) toast(context, 'Saved.');
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Field(label: 'Address', controller: _address, maxLength: 200),
      Field(label: 'Area', controller: _area, maxLength: 100),
      Field(label: 'City', controller: _city, maxLength: 100),
      Field(
        label: 'PIN code',
        controller: _pin,
        maxLength: 6,
        keyboard: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
      ),
      Text('Timings', style: T.h3),
      for (var d = 1; d <= 7; d++) ...[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeTrackColor: T.accent,
          title: Text(weekdayNames[d - 1], style: T.body),
          subtitle: _hours[d] == null ? Text('Closed', style: T.small) : null,
          value: _hours[d] != null,
          onChanged: (on) => setState(() => _hours[d] = on ? ['10:00', '19:00'] : null),
        ),
        if (_hours[d] != null)
          Row(
            children: [
              for (final (i, label) in [(0, 'Opens'), (1, 'Closes')]) ...[
                Expanded(
                  child: SelectField<String>(
                    label: label,
                    items: _times,
                    value: _hours[d]![i],
                    onChanged: (v) => setState(() => _hours[d]![i] = v ?? _hours[d]![i]),
                  ),
                ),
                if (i == 0) const SizedBox(width: 10),
              ],
            ],
          ),
      ],
      const Gap(8),
      ErrorBox(_error),
      Btn.small('Save timings', kind: BtnKind.primary, busyLabel: 'Saving…', onPressed: _save),
    ],
  );
}
