import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/format.dart';
import '../../../core/rules/rules.dart' as rules;
import '../../../core/state.dart';
import '../../../core/widgets/ui.dart';
import '../data/verification_repository.dart';

/// B0: on Home, Find and Account for dentists (not on Verification or My profile).
class VerificationBanner extends ConsumerWidget {
  const VerificationBanner({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dp = ref.watch(sessionProvider).value?.dentistProfile;
    if (dp == null) return const SizedBox.shrink();
    final v = ref.watch(verificationProvider).value;
    if (v == null) return const SizedBox.shrink();
    final reqs = [for (final r in v.requirements) (key: r.key, label: r.label, done: r.done)];
    final b = rules.banner(dp.verificationStatus, v.vcase?.raw, reqs, v.canSubmit, fmtDateIso);
    if (b == null) return const SizedBox.shrink();
    final color = switch (b.tone) {
      'warning' => T.warning,
      'danger' => T.error,
      'info' => T.info,
      _ => T.accent,
    };
    final p = b.progress;
    final pct = p == null ? 0 : (p.done * 100 / p.total).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: b.tone == 'warning' || b.tone == 'danger',
        child: CardBox(
          edge: color,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(b.eyebrow, color: color),
              const Gap(6),
              Text(b.title, style: T.h3.copyWith(fontSize: 16)),
              const Gap(6),
              Text(b.body, style: T.bodyMuted),
              if (b.note != null) ...[
                const Gap(10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: T.surface2, borderRadius: BorderRadius.circular(T.radiusSm)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Message from the verification team', style: T.small.copyWith(fontWeight: FontWeight.w700)),
                      const Gap(4),
                      Text(b.note!, style: T.body),
                    ],
                  ),
                ),
              ],
              if (p != null) ...[
                const Gap(12),
                Row(
                  children: [
                    Expanded(child: Text('${p.done} of ${p.total} steps complete', style: T.small)),
                    Text('$pct%', style: T.small),
                  ],
                ),
                const Gap(6),
                ProgressBar(p.done / p.total, color: color),
              ],
              if (b.checklist.isNotEmpty) ...[
                const Gap(12),
                Eyebrow(p != null ? 'Still to do' : 'Keep these ready'),
                const Gap(6),
                for (final x in b.checklist)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('•  ', style: T.bodyMuted),
                        Expanded(child: Text(x, style: T.bodyMuted)),
                      ],
                    ),
                  ),
              ],
              const Gap(12),
              Btn.small(b.cta, kind: BtnKind.primary, onPressed: () => context.go('/verify')),
            ],
          ),
        ),
      ),
    );
  }
}
