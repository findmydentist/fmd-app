import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/api/api_error.dart';
import '../../core/models/json.dart';
import '../../core/widgets/scaffolds.dart';
import '../../core/widgets/ui.dart';
import 'business_repository.dart';

/// FMD Scholar home, for dental students with the student membership (as on the website).
class ScholarScreen extends ConsumerWidget {
  const ScholarScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(scholarProvider);
    return PushedPage(
      title: 'FMD Scholar',
      children: r.when(
        loading: () => [const SkeletonList(count: 4, height: 80)],
        error: (e, _) => ApiError.from(e).status == 403
            ? [
                Text('FMD Scholar is for dental students', style: T.title),
                const Gap(8),
                Text(ApiError.from(e).message, style: T.bodyMuted),
                const Gap(14),
                Btn('See memberships', onPressed: () => context.push('/membership')),
              ]
            : [ErrorView(e, onRetry: () => ref.invalidate(scholarProvider))],
        data: (d) {
          final s = d['student'] as J?;
          return [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(T.radius),
                gradient: const LinearGradient(colors: [Color(0xFF1B2A57), Color(0xFF0E1530)]),
              ),
              child: Row(
                children: [
                  Image.asset('assets/img/mascot-guide-1024.webp', height: 80, excludeFromSemantics: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Eyebrow('FMD Scholar', color: T.accent),
                        const Gap(4),
                        Text('Study by topic', style: T.cardTitle),
                        if (s != null) Text('${s['year']} · ${s['college']}', style: T.small),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Gap(16),
            for (final t in objs(d['topics']))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CardBox(
                  onTap: () => context.push('/scholar/${t['id']}'),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t['subject'] as String, style: T.small.copyWith(color: T.accent)),
                            Text(t['title'] as String, style: T.h3),
                            Text(
                              t['best'] == null
                                  ? 'Not started'
                                  : 'Best quiz score ${t['best']} of 5 · ${t['done']} tries',
                              style: T.small,
                            ),
                          ],
                        ),
                      ),
                      const FmdIcon('chev', size: 18, color: T.muted),
                    ],
                  ),
                ),
              ),
            Text('For learning only. Never use it to decide care for a real patient.', style: T.small),
          ];
        },
      ),
    );
  }
}

class ScholarTopicScreen extends ConsumerStatefulWidget {
  const ScholarTopicScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<ScholarTopicScreen> createState() => _ScholarTopicScreenState();
}

class _ScholarTopicScreenState extends ConsumerState<ScholarTopicScreen> {
  int _tab = 0, _card = 0, _viva = 0;
  bool _flipped = false, _revealed = false;
  final _answers = <int, int>{};
  J? _result;

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(scholarTopicProvider(widget.id));
    return PushedPage(
      title: 'FMD Scholar',
      children: r.when(
        loading: () => [const SkeletonList(count: 3, height: 100)],
        error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(scholarTopicProvider(widget.id)))],
        data: (t) => [
          Text(t['subject'] as String, style: T.small.copyWith(color: T.accent)),
          Text(t['title'] as String, style: T.title.copyWith(fontSize: 22)),
          const Gap(14),
          Segmented(
            tabs: const ['Notes', 'Cards', 'Quiz', 'Viva'],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const Gap(14),
          ...switch (_tab) {
            0 => [for (final s in (t['summary'] as List).cast<String>()) Notice(s, icon: 'check', color: T.accent)],
            1 => _cards(objs(t['flashcards'])),
            2 => _quiz(objs(t['quiz'])),
            _ => _vivaView(objs(t['viva'])),
          },
        ],
      ),
    );
  }

  List<Widget> _cards(List<J> cards) {
    final c = cards[_card % cards.length];
    return [
      Semantics(
        button: true,
        label: _flipped ? 'Answer: ${c['back']}' : 'Card: ${c['front']}. Tap to turn over.',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => setState(() => _flipped = !_flipped),
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
            height: 220,
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _flipped ? T.soft : T.surface,
              borderRadius: BorderRadius.circular(T.radius),
              border: Border.all(color: _flipped ? T.accent : T.border),
            ),
            child: Text(
              _flipped ? c['back'] as String : c['front'] as String,
              textAlign: TextAlign.center,
              style: _flipped ? T.body.copyWith(fontSize: 16) : T.cardTitle,
            ),
          ),
        ),
      ),
      const Gap(8),
      Text(
        'Tap to turn over · ${_card % cards.length + 1} of ${cards.length}',
        style: T.small,
        textAlign: TextAlign.center,
      ),
      const Gap(12),
      Row(
        children: [
          Expanded(
            child: Btn.secondary(
              'Previous',
              onPressed: () => setState(() {
                _card = (_card - 1 + cards.length) % cards.length;
                _flipped = false;
              }),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Btn(
              'Next',
              onPressed: () => setState(() {
                _card = (_card + 1) % cards.length;
                _flipped = false;
              }),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _quiz(List<J> quiz) => [
    for (final (i, q) in quiz.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${i + 1}. ${q['q']}', style: T.h3),
              const Gap(8),
              RadioGroup<int>(
                groupValue: _answers[i],
                onChanged: (v) {
                  if (_result == null && v != null) setState(() => _answers[i] = v);
                },
                child: Column(
                  children: [
                    for (final (j, o) in (q['options'] as List).cast<String>().indexed)
                      RadioListTile<int>(
                        contentPadding: EdgeInsets.zero,
                        value: j,
                        enabled: _result == null,
                        title: Text(
                          o,
                          style: T.body.copyWith(
                            color: _result == null
                                ? T.fg
                                : (j == q['answer'] ? T.ok : (_answers[i] == j ? T.error : T.fg)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (_result != null) Text(q['why'] as String, style: T.small),
            ],
          ),
        ),
      ),
    if (_result != null) ...[
      Notice('You scored ${_result!['score']} of ${_result!['of']}.', color: T.ok, icon: 'check'),
      Btn.secondary(
        'Try again',
        onPressed: () => setState(() {
          _answers.clear();
          _result = null;
        }),
      ),
    ] else
      Btn(
        'Check answers',
        onPressed: () async {
          try {
            final r = await ref.read(businessRepoProvider).submitQuiz(widget.id, [
              for (var i = 0; i < quiz.length; i++) _answers[i],
            ]);
            setState(() => _result = r);
          } catch (e) {
            if (mounted) toast(context, ApiError.from(e).message);
          }
        },
      ),
  ];

  List<Widget> _vivaView(List<J> viva) {
    final q = viva[_viva % viva.length];
    return [
      Text('Question ${_viva % viva.length + 1} of ${viva.length}', style: T.small),
      const Gap(6),
      CardBox(child: Text(q['q'] as String, style: T.cardTitle)),
      const Gap(12),
      Text('Answer out loud first, then check the outline.', style: T.bodyMuted),
      const Gap(12),
      if (_revealed) ...[
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('A good answer covers', style: T.h3),
              const Gap(8),
              for (final o in (q['outline'] as List).cast<String>())
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('•  $o', style: T.body),
                ),
              const Gap(8),
              Text('Examiner follows up: ${q['follow_up']}', style: T.bodyMuted.copyWith(fontStyle: FontStyle.italic)),
            ],
          ),
        ),
        const Gap(12),
        Btn(
          'Next question',
          onPressed: () => setState(() {
            _viva++;
            _revealed = false;
          }),
        ),
      ] else
        Btn('Show the outline', onPressed: () => setState(() => _revealed = true)),
    ];
  }
}
