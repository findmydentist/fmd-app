import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/models/json.dart';
import '../../../core/models/me.dart';
import '../../../core/reference.dart';
import '../../../core/rules/rules.dart' as rules;
import '../../../core/state.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
import '../data/dentist_profile_repository.dart';
import 'my_profile_screen.dart' show rowSections;

DentistProfile _dp(WidgetRef ref) => ref.read(sessionProvider).value!.dentistProfile!;
int get _thisYear => DateTime.now().year;

/// Error box + Save / Cancel, the same on every editor.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.error, required this.onSave});
  final String? error;
  final Future<void> Function() onSave;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ErrorBox(error),
      Row(
        children: [
          Expanded(
            child: Btn('Save', busyLabel: 'Saving…', onPressed: onSave),
          ),
          const SizedBox(width: 10),
          Expanded(child: Btn.secondary('Cancel', onPressed: () => context.pop())),
        ],
      ),
    ],
  );
}

/// Runs a save; on success leaves the editor, on failure shows the API's message.
mixin _Saves<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  String? error;
  Future<void> save(Future<void> Function() call, {String? problem}) async {
    if (problem != null) return setState(() => error = problem);
    setState(() => error = null);
    try {
      await call();
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) setState(() => error = ApiError.from(e).message);
    }
  }
}

Widget _toggle(String label, bool on, VoidCallback? onTap) => FilterChip(
  label: Text(label, style: TextStyle(fontSize: 12.5, color: on ? T.accent : T.fg)),
  selected: on,
  showCheckmark: true,
  checkmarkColor: T.accent,
  selectedColor: T.soft,
  backgroundColor: T.surface2,
  side: BorderSide.none,
  shape: const StadiumBorder(),
  onSelected: onTap == null ? null : (_) => onTap(),
);

// ───────────────────────────── About ─────────────────────────────

class AboutEditor extends ConsumerStatefulWidget {
  const AboutEditor({super.key});
  @override
  ConsumerState<AboutEditor> createState() => _AboutEditorState();
}

class _AboutEditorState extends ConsumerState<AboutEditor> with _Saves {
  late final _c = TextEditingController(text: _dp(ref).about ?? '');
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PushedPage(
    title: 'About',
    bottom: _SaveBar(
      error: error,
      onSave: () => save(
        () => ref
            .read(dentistProfileRepoProvider)
            .saveDetails(
              about: _c.text.trim().isEmpty ? null : _c.text.trim(),
              languages: _dp(ref).languages, // send both: it replaces both
            ),
      ),
    ),
    children: [
      TextField(
        controller: _c,
        maxLength: 1500,
        maxLines: 10,
        minLines: 7,
        onChanged: (_) => setState(() {}),
        style: T.body,
        decoration: const InputDecoration(
          counterText: '',
          hintText:
              'e.g. I completed my MDS in Paediatric & Preventive Dentistry and have treated children for '
              'over 15 years. I focus on painless, preventive care…',
        ),
      ),
      const Gap(6),
      Text('${_c.text.length} / 1500', style: T.small),
      const Gap(6),
      Text("Don't include phone numbers, prices or offers. FMD may hide text that breaks these rules.", style: T.small),
    ],
  );
}

// ───────────────────────────── Areas of practice ─────────────────────────────

class AreasEditor extends ConsumerStatefulWidget {
  const AreasEditor({super.key});
  @override
  ConsumerState<AreasEditor> createState() => _AreasEditorState();
}

class _AreasEditorState extends ConsumerState<AreasEditor> with _Saves {
  late final List<String> _pick = [for (final i in _dp(ref).practiceAreas) i.code!];

  @override
  Widget build(BuildContext context) {
    final areas = ref.watch(practiceAreasProvider);
    return PushedPage(
      title: 'Areas of practice',
      bottom: _SaveBar(
        error: error,
        onSave: () {
          final entries = [
            for (final c in _pick) <String, dynamic>{'code': c},
          ];
          final existing = {for (final i in _dp(ref).practiceAreas) i.code: i.id};
          return save(
            () => ref.read(dentistProfileRepoProvider).saveItems('practice_area', [
              for (final c in _pick) {'id': existing[c], 'code': c},
            ]),
            problem: rules.itemsProblem('practice_area', entries, _thisYear),
          );
        },
      ),
      children: [
        Text(
          'What you do a lot of, up to 10. Specialist titles come only from a verified MDS, shown under Education.',
          style: T.small,
        ),
        const Gap(14),
        areas.when(
          loading: () => const SkeletonList(count: 2, height: 60),
          error: (e, _) => ErrorView(e, onRetry: () => ref.invalidate(practiceAreasProvider)),
          data: (all) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final MapEntry(key: code, value: name) in all.entries)
                _toggle(
                  name,
                  _pick.contains(code),
                  !_pick.contains(code) && _pick.length >= 10
                      ? null
                      : () => setState(() => _pick.contains(code) ? _pick.remove(code) : _pick.add(code)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────── Treatments ─────────────────────────────

class TreatmentsEditor extends ConsumerStatefulWidget {
  const TreatmentsEditor({super.key});
  @override
  ConsumerState<TreatmentsEditor> createState() => _TreatmentsEditorState();
}

class _TreatmentsEditorState extends ConsumerState<TreatmentsEditor> with _Saves {
  late final List<String> _pick = [
    for (final i in _dp(ref).treatments)
      if (i.code != null) i.code!,
  ];
  late final List<({String? id, String title})> _others = [
    for (final i in _dp(ref).treatments)
      if (i.code == null) (id: i.id, title: i.title ?? i.label),
  ];
  final _search = TextEditingController();
  final _new = TextEditingController();

  int get _total => _pick.length + _others.length;

  @override
  void dispose() {
    _search.dispose();
    _new.dispose();
    super.dispose();
  }

  void _addOther() {
    final title = _new.text.trim();
    if (_total >= 60 || title.length < 3 || _others.any((o) => o.title.toLowerCase() == title.toLowerCase())) return;
    setState(() {
      _others.add((id: null, title: title));
      _new.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final treatments = ref.watch(treatmentsProvider);
    final term = _search.text.trim().toLowerCase();
    return PushedPage(
      title: 'Treatments offered',
      bottom: _SaveBar(
        error: error,
        onSave: () {
          final existing = {
            for (final i in _dp(ref).treatments)
              if (i.code != null) i.code: i.id,
          };
          final entries = <J>[
            for (final c in _pick) {'id': existing[c], 'code': c},
            for (final o in _others) {'id': o.id, 'title': o.title},
          ];
          return save(
            () => ref.read(dentistProfileRepoProvider).saveItems('treatment', entries),
            problem: rules.itemsProblem('treatment', entries, _thisYear),
          );
        },
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search treatments',
                  prefixIcon: Padding(
                    padding: EdgeInsets.all(12),
                    child: FmdIcon('search', size: 18, color: T.muted),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text('$_total of 60 selected', style: T.small),
          ],
        ),
        const Gap(14),
        ...treatments.when(
          loading: () => [const SkeletonList(count: 3, height: 70)],
          error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(treatmentsProvider))],
          data: (all) {
            final groups = <String, List<Treatment>>{};
            for (final t in all.where((t) => term.isEmpty || t.name.toLowerCase().contains(term))) {
              (groups[t.group] ??= []).add(t);
            }
            if (groups.isEmpty) {
              return [Text('No treatment matches “${_search.text.trim()}”. Add it below.', style: T.small)];
            }
            return [
              for (final g in groups.entries) ...[
                Eyebrow(g.key),
                const Gap(8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in g.value)
                      _toggle(
                        t.name,
                        _pick.contains(t.code),
                        !_pick.contains(t.code) && _total >= 60
                            ? null
                            : () => setState(() => _pick.contains(t.code) ? _pick.remove(t.code) : _pick.add(t.code)),
                      ),
                  ],
                ),
                const Gap(16),
              ],
            ];
          },
        ),
        const Eyebrow('Not in the list'),
        const Gap(8),
        if (_others.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, o) in _others.indexed)
                InputChip(
                  label: Text(o.title, style: const TextStyle(fontSize: 12.5)),
                  backgroundColor: T.surface2,
                  side: BorderSide.none,
                  deleteButtonTooltipMessage: 'Remove ${o.title}',
                  onDeleted: () => setState(() => _others.removeAt(i)),
                ),
            ],
          ),
        const Gap(8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _new,
                maxLength: 100,
                onSubmitted: (_) => _addOther(),
                decoration: const InputDecoration(counterText: '', hintText: 'e.g. Maxillary obturator fixing'),
              ),
            ),
            const SizedBox(width: 8),
            Btn.small('Add', onPressed: _total >= 60 ? null : _addOther),
          ],
        ),
      ],
    );
  }
}

// ───────────────────────────── Languages ─────────────────────────────

class LanguagesEditor extends ConsumerStatefulWidget {
  const LanguagesEditor({super.key});
  @override
  ConsumerState<LanguagesEditor> createState() => _LanguagesEditorState();
}

class _LanguagesEditorState extends ConsumerState<LanguagesEditor> with _Saves {
  late final Map<String, String> _langs = {for (final l in _dp(ref).languageOptions) l.code: l.display};
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  String _label(J l) =>
      l['native'] != null && l['native'] != l['name'] ? '${l['name']} (${l['native']})' : l['name'] as String;

  @override
  Widget build(BuildContext context) {
    final full = _langs.length >= 15;
    final q = _q.text.trim();
    // Server search: same order as the web (core/languages.py search()).
    final results = q.isEmpty ? null : ref.watch(languageSearchProvider(q));
    final common = ref.watch(languageSearchProvider('')).value ?? const [];
    return PushedPage(
      title: 'Languages you speak',
      bottom: _SaveBar(
        error: error,
        onSave: () => save(
          () =>
              ref.read(dentistProfileRepoProvider).saveDetails(about: _dp(ref).about, languages: _langs.keys.toList()),
        ),
      ),
      children: [
        Text('Patients often look for a dentist who speaks their language.', style: T.small),
        const Gap(12),
        if (_langs.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final MapEntry(key: code, value: label) in _langs.entries)
                InputChip(
                  label: Text(label, style: const TextStyle(fontSize: 12.5, color: T.accent)),
                  backgroundColor: T.soft,
                  side: BorderSide.none,
                  deleteButtonTooltipMessage: 'Remove $label',
                  onDeleted: () => setState(() => _langs.remove(code)),
                ),
            ],
          ),
        const Gap(14),
        Field(
          label: 'Add a language',
          controller: _q,
          enabled: !full,
          maxLength: 50,
          hint: full ? 'You can add up to 15 languages' : 'Search any language, e.g. French or Français',
          onChanged: (_) => setState(() {}),
        ),
        if (results != null)
          results.when(
            loading: () => const Skeleton(height: 44),
            error: (e, _) => ErrorView(e),
            data: (list) {
              final shown = list.where((l) => !_langs.containsKey(l['code'])).take(8).toList();
              if (shown.isEmpty) return Text('No language matches “$q”. Try its English name.', style: T.small);
              return CardBox(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (final l in shown)
                      ListTile(
                        minTileHeight: 48,
                        title: Text(l['name'] as String, style: T.body.copyWith(fontWeight: FontWeight.w700)),
                        subtitle: l['native'] != null && l['native'] != l['name']
                            ? Text(l['native'] as String, style: T.small)
                            : null,
                        onTap: full
                            ? null
                            : () => setState(() {
                                _langs[l['code'] as String] = _label(l);
                                _q.clear();
                              }),
                      ),
                  ],
                ),
              );
            },
          ),
        if (!full && common.any((l) => !_langs.containsKey(l['code']))) ...[
          const Gap(14),
          const Eyebrow('Common in India'),
          const Gap(8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in common.where((l) => !_langs.containsKey(l['code'])))
                ActionChip(
                  label: Text('+ ${l['name']}', style: const TextStyle(fontSize: 12.5)),
                  backgroundColor: T.surface2,
                  side: BorderSide.none,
                  onPressed: () => setState(() => _langs[l['code'] as String] = _label(l)),
                ),
            ],
          ),
        ],
        const Gap(12),
        Text('${_langs.length} of 15. Add only languages you can consult in.', style: T.small),
      ],
    );
  }
}

// ───────────────────────────── Experience / awards / memberships ─────────────────────────────

class _Row {
  _Row({
    this.id,
    String title = '',
    String org = '',
    String city = '',
    String start = '',
    String end = '',
    this.current = false,
  }) : title = TextEditingController(text: title),
       org = TextEditingController(text: org),
       city = TextEditingController(text: city),
       start = TextEditingController(text: start),
       end = TextEditingController(text: end);
  final String? id;
  final TextEditingController title, org, city, start, end;
  bool current;
  void dispose() {
    for (final c in [title, org, city, start, end]) {
      c.dispose();
    }
  }
}

class RowsEditor extends ConsumerStatefulWidget {
  const RowsEditor(this.kind, {super.key});
  final String kind;
  @override
  ConsumerState<RowsEditor> createState() => _RowsEditorState();
}

class _RowsEditorState extends ConsumerState<RowsEditor> with _Saves {
  String get kind => widget.kind;
  late final List<_Row> _rows = () {
    final items = _dp(ref).section(kind);
    return items.isEmpty
        ? [_Row(current: kind == 'experience')]
        : [
            for (final i in items)
              _Row(
                id: i.id,
                title: i.title ?? '',
                org: i.organisation ?? '',
                city: i.city ?? '',
                start: i.startYear?.toString() ?? '',
                end: i.endYear?.toString() ?? '',
                current: kind == 'experience' && i.endYear == null,
              ),
          ];
  }();

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _save() {
    int? n(TextEditingController c) => c.text.trim().isEmpty ? null : int.tryParse(c.text.trim());
    String? s(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final entries = <J>[
      for (final r in _rows)
        if (r.title.text.trim().isNotEmpty || r.org.text.trim().isNotEmpty)
          {
            'id': r.id,
            'title': r.title.text.trim(),
            'organisation': kind == 'membership' ? null : s(r.org),
            'city': kind == 'experience' ? s(r.city) : null,
            'start_year': n(r.start),
            'end_year': kind == 'experience' && !r.current ? n(r.end) : null,
          },
    ];
    return save(
      () => ref.read(dentistProfileRepoProvider).saveItems(kind, entries),
      problem: rules.itemsProblem(kind, entries, _thisYear),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = rowSections[kind]!;
    final year = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)];
    return PushedPage(
      title: m.title,
      bottom: _SaveBar(error: error, onSave: _save),
      children: [
        Text(m.hint, style: T.small),
        const Gap(14),
        for (final (i, r) in _rows.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow('${m.title} ${i + 1}'),
                  const Gap(10),
                  Field(
                    label: switch (kind) {
                      'experience' => 'Role',
                      'award' => 'Award or certification',
                      _ => 'Association',
                    },
                    controller: r.title,
                    maxLength: 200,
                    hint: switch (kind) {
                      'experience' => 'e.g. Consultant dentist',
                      'award' => 'e.g. Certified in implants',
                      _ => 'e.g. Indian Dental Association',
                    },
                  ),
                  if (kind != 'membership')
                    Field(
                      label: kind == 'experience' ? 'Clinic, hospital or college' : 'Given by',
                      optional: kind == 'award',
                      controller: r.org,
                      maxLength: 200,
                      hint: kind == 'experience' ? 'e.g. Chisel Dental' : 'e.g. Nobel Biocare',
                    ),
                  if (kind == 'experience') Field(label: 'City', optional: true, controller: r.city, maxLength: 100),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Field(
                          label: switch (kind) {
                            'experience' => 'From (year)',
                            'award' => 'Year',
                            _ => 'Member since',
                          },
                          optional: kind != 'experience',
                          controller: r.start,
                          keyboard: TextInputType.number,
                          formatters: year,
                        ),
                      ),
                      if (kind == 'experience') ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Field(
                            label: 'To (year)',
                            controller: r.end,
                            enabled: !r.current,
                            keyboard: TextInputType.number,
                            formatters: year,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (kind == 'experience')
                    CheckRow(
                      value: r.current,
                      onChanged: (v) => setState(() => r.current = v),
                      label: const Text('I work here now'),
                    ),
                  Row(
                    children: [
                      if (i > 0)
                        RoundIconButton(
                          'up',
                          label: 'Move up',
                          onTap: () => setState(() {
                            _rows[i] = _rows[i - 1];
                            _rows[i - 1] = r;
                          }),
                        ),
                      if (i > 0) const SizedBox(width: 8),
                      Btn.small('Remove', icon: 'trash', onPressed: () => setState(() => _rows.removeAt(i).dispose())),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (_rows.length < 30) Btn.secondary('+ ${m.add}', onPressed: () => setState(() => _rows.add(_Row()))),
      ],
    );
  }
}
