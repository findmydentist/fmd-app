import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/format.dart';
import '../../../core/models/json.dart';
import '../../../core/state.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
import '../data/records_repository.dart';
import 'record_screen.dart';
import 'record_widgets.dart';

/// Clinic OS: what patients have shared with this clinic (owners and dentists).
class ClinicSharedScreen extends ConsumerWidget {
  const ClinicSharedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinic = ref.watch(activeClinicProvider);
    if (clinic == null) return const PushedPage(title: 'Shared with us', children: []);
    final r = ref.watch(sharedWithClinicProvider(clinic));
    return PushedPage(
      title: 'Shared with us',
      children: [
        const Notice('Patients chose to share these. Each time you open one, they can see it.', icon: 'lock'),
        ...r.when(
          loading: () => [const SkeletonList(count: 2, height: 160)],
          error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(sharedWithClinicProvider(clinic)))],
          data: (shares) => [
            if (shares.isEmpty) const StateView(icon: 'folder', title: 'Nothing shared right now'),
            for (final s in shares)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: CardBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s['patient_name'] as String, style: T.h3),
                      Text('Until ${fmtDateIso(s['expires_at'] as String)}', style: T.small),
                      if (s['note'] != null) Text('“${s['note']}”', style: T.bodyMuted),
                      const Gap(8),
                      for (final x in objs(s['records']).map(HealthRecord.fromJson))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: T.surface2, borderRadius: BorderRadius.circular(10)),
                            alignment: Alignment.center,
                            child: FmdIcon('file', size: 20, color: typeColors[x.type]),
                          ),
                          title: Text(x.title, style: T.body),
                          subtitle: Text('${recordTypes[x.type]} · ${fmtDateIso(x.date)}', style: T.small),
                          trailing: const FmdIcon('eye', size: 18, color: T.muted),
                          // Opening fetches the file, which is checked and logged for the patient each time.
                          onTap: !x.isImage
                              ? () => toast(context, 'PDF preview is not available in the demo.')
                              : () {
                                  final path = '/clinics/$clinic/shared/${s['id']}/records/${x.id}/file';
                                  ref.invalidate(recordFileProvider(path));
                                  RecordViewer.open(context, path: path, type: x.type, title: x.title);
                                },
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
