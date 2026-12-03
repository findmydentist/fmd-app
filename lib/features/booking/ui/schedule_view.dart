import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/widgets/ui.dart';
import '../data/booking_repository.dart';

/// A clinic's address and weekly timings.
class ScheduleView extends StatelessWidget {
  const ScheduleView(this.c, {super.key});
  final ClinicSchedule c;
  @override
  Widget build(BuildContext context) {
    final address = [c.address, c.area, '${c.city} ${c.pincode}'.trim()].where((s) => s.isNotEmpty).join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(c.address.isEmpty ? 'Address not added yet' : address, style: T.bodyMuted),
        const Gap(12),
        Text('Timings', style: T.label),
        const Gap(4),
        for (var d = 1; d <= 7; d++)
          InfoRow(
            weekdayNames[d - 1],
            c.hours[d] == null ? 'Closed' : '${fmtTime(c.hours[d]![0])} – ${fmtTime(c.hours[d]![1])}',
          ),
      ],
    );
  }
}
