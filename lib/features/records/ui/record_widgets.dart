import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/widgets/ui.dart';
import '../data/records_repository.dart';

const typeColors = {
  'xray': Color(0xFF59A8FF),
  'report': Color(0xFF8FB0FF),
  'plan': Color(0xFF2FBF71),
  'prescription': Color(0xFFF5B14A),
  'photo': Color(0xFFE58BD0),
  'invoice': Color(0xFF9EA7B9),
  'other': Color(0xFF9EA7B9),
};

/// A record's picture, or a coloured document tile for PDFs.
class RecordImage extends ConsumerWidget {
  const RecordImage({
    super.key,
    required this.path,
    required this.type,
    required this.isImage,
    this.fit = BoxFit.cover,
  });
  final String path, type;
  final bool isImage;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = typeColors[type] ?? T.muted;
    Widget tile(Widget child) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: .22), T.surface2],
        ),
      ),
      child: Center(child: child),
    );
    if (!isImage) return tile(FmdIcon('file', size: 40, color: color));
    return ref
        .watch(recordFileProvider(path))
        .when(
          loading: () => const Skeleton(height: double.infinity, radius: 0),
          error: (_, _) => tile(FmdIcon('alert', size: 28, color: color)),
          data: (bytes) => ColoredBox(
            color: type == 'xray' ? Colors.black : const Color(0xFFF4F6FA),
            child: Image.memory(bytes, fit: fit, alignment: Alignment.topCenter, gaplessPlayback: true),
          ),
        );
  }
}

class RecordCard extends StatelessWidget {
  const RecordCard(this.r, {super.key, required this.onTap, this.path});
  final HealthRecord r;
  final VoidCallback onTap;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final color = typeColors[r.type] ?? T.muted;
    return Semantics(
      button: true,
      label: '${r.title}, ${recordTypes[r.type]}${r.shared ? ', shared' : ''}',
      child: CardBox(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'record-${r.id}',
                    child: RecordImage(path: path ?? '/me/records/${r.id}/file', type: r.type, isImage: r.isImage),
                  ),
                  if (r.shared)
                    const Positioned(
                      top: 8,
                      right: 8,
                      child: _Chip('Shared', icon: 'share', color: T.accent),
                    ),
                ],
              ),
            ),
            Container(height: 3, color: color),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.label),
                  const Gap(4),
                  Text(
                    recordTypes[r.type] ?? r.type,
                    style: T.small.copyWith(color: color, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, {required this.icon, required this.color});
  final String text, icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FmdIcon(icon, size: 11, color: Colors.white),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

/// "Only you can see these": the privacy promise, always on top of the library.
class PrivacyBanner extends StatelessWidget {
  const PrivacyBanner({super.key, required this.count, required this.shares});
  final int count, shares;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(T.radius),
      border: Border.all(color: T.border),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF14254D), Color(0xFF0B1226)],
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(color: T.soft, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: const FmdIcon('lock', size: 22, color: T.accent),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Private to you', style: T.h3),
              const Gap(2),
              Text(
                '$count record${count == 1 ? '' : 's'} · ${shares == 0 ? 'shared with no one' : '$shares active share${shares == 1 ? '' : 's'}'}',
                style: T.small,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
