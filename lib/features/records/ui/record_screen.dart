import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/format.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
import '../data/records_repository.dart';
import 'record_widgets.dart';
import 'share_sheet.dart';

/// Full screen, pinch to zoom.
class RecordViewer extends StatelessWidget {
  const RecordViewer({super.key, required this.path, required this.type, required this.title});
  final String path, type, title;
  static Future<void> open(BuildContext context, {required String path, required String type, required String title}) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RecordViewer(path: path, type: type, title: title),
        ),
      );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 6,
              child: Center(
                child: RecordImage(path: path, type: type, isImage: true, fit: BoxFit.contain),
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: RoundIconButton('x', label: 'Close', onTap: () => Navigator.pop(context)),
          ),
          Positioned(
            bottom: 14,
            left: 16,
            right: 16,
            child: Text('$title · pinch to zoom', textAlign: TextAlign.center, style: T.small),
          ),
        ],
      ),
    ),
  );
}

class RecordScreen extends ConsumerWidget {
  const RecordScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(recordProvider(id));
    return PushedPage(
      title: 'Records',
      onBack: () => context.canPop() ? context.pop() : context.go('/records'),
      children: r.when(
        skipLoadingOnReload: true,
        loading: () => [const Skeleton(height: 280, radius: T.radius), const Gap(12), const SkeletonList(count: 2)],
        error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(recordProvider(id)))],
        data: (x) {
          final path = '/me/records/${x.id}/file';
          return [
            Semantics(
              button: x.isImage,
              label: x.isImage ? 'Open ${x.title} full screen' : x.title,
              child: GestureDetector(
                onTap: x.isImage ? () => RecordViewer.open(context, path: path, type: x.type, title: x.title) : null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(T.radius),
                  child: SizedBox(
                    height: 300,
                    width: double.infinity,
                    child: Hero(
                      tag: 'record-${x.id}',
                      child: RecordImage(path: path, type: x.type, isImage: x.isImage),
                    ),
                  ),
                ),
              ),
            ),
            if (x.isImage)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Tap to view full screen', style: T.small),
              ),
            const Gap(14),
            Semantics(header: true, child: Text(x.title, style: T.title.copyWith(fontSize: 22))),
            const Gap(8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Pill(recordTypes[x.type] ?? x.type, color: typeColors[x.type] ?? T.muted),
                if (x.shared) const Pill('Shared', color: T.accent, icon: 'share'),
              ],
            ),
            const Gap(14),
            Row(
              children: [
                Expanded(
                  child: Btn(
                    'Share',
                    icon: 'share',
                    onPressed: () => showShareSheet(context, selected: [x.id]),
                  ),
                ),
                if (x.source == 'you') ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Btn(
                      'Delete',
                      icon: 'trash',
                      kind: BtnKind.danger,
                      onPressed: () async {
                        final ok = await confirm(
                          context,
                          title: 'Delete record',
                          body: 'Delete “${x.title}”? This can\'t be undone.',
                          ok: 'Delete',
                          danger: true,
                        );
                        if (!ok) return;
                        try {
                          await ref.read(recordsRepoProvider).delete(x.id);
                          if (context.mounted) context.pop();
                        } catch (e) {
                          if (context.mounted) toast(context, ApiError.from(e).message);
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
            const Gap(14),
            CardBox(
              child: Column(
                children: [
                  InfoRow('Date', fmtDateIso(x.date)),
                  InfoRow('From', x.from),
                  if (x.note != null) InfoRow('Note', x.note),
                  InfoRow('File', '${x.isImage ? 'Image' : 'PDF'} · ${(x.size / 1024).ceil()} KB'),
                ],
              ),
            ),
            const Gap(12),
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Access history', sub: 'Every time this was added, shared or opened.'),
                  for (final (i, e) in x.access.indexed)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: e['what'] == 'viewed' ? T.warning : T.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              if (i < x.access.length - 1) Expanded(child: Container(width: 1.5, color: T.border)),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${e['who']} ${e['what']}', style: T.body),
                                  Text(fmtDateIso(e['at'] as String), style: T.small),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ];
        },
      ),
    );
  }
}
