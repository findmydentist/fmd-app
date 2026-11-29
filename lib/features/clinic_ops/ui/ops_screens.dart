// Phase 3 screens, laid out as the website's phone view (fmd-website/web, /clinic/[clinicId]).
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/models/json.dart';
import '../../../core/rules/rules.dart' as rules;
import '../../../core/state.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
import '../../booking/data/booking_repository.dart' show fmtDay, fmtTime;
import '../../clinic/data/clinic_repository.dart';
import '../data/ops_repository.dart';

Color _statusColor(String s) => switch (s) {
  'confirmed' => T.accent,
  'checked_in' => T.info,
  'completed' => T.ok,
  'unconfirmed' => T.warning,
  'no_show' => T.error,
  _ => T.muted,
};

/// One visit with the actions its status allows.
class VisitTile extends ConsumerWidget {
  const VisitTile(this.v, {super.key, required this.clinic});
  final Visit v;
  final String clinic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> set(String status) async {
      try {
        await ref.read(opsRepoProvider).setStatus(clinic, v, status);
      } catch (e) {
        if (context.mounted) toast(context, ApiError.from(e).message);
      }
    }

    final actions = switch (v.status) {
      'unconfirmed' => [('Confirm', 'confirmed'), ('Cancel', 'cancelled')],
      'confirmed' => [('Check in', 'checked_in'), ('No-show', 'no_show'), ('Cancel', 'cancelled')],
      'checked_in' => [('Complete', 'completed')],
      _ => <(String, String)>[],
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CardBox(
        onTap: v.patientId == null ? null : () => context.push('/clinic-patient/${v.patientId}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('${fmtTime(v.time)} · ${v.patientName}', style: T.h3)),
                Pill(visitStatus[v.status] ?? v.status, color: _statusColor(v.status)),
              ],
            ),
            const Gap(4),
            Text('${v.type} · ${v.dentist}', style: T.small),
            if (v.viaFmd) const Padding(padding: EdgeInsets.only(top: 6), child: Pill('Booked on FMD')),
            if (actions.isNotEmpty) ...[
              const Gap(10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (label, status) in actions)
                    Btn.small(
                      label,
                      kind: status == actions.first.$2 ? BtnKind.primary : BtnKind.secondary,
                      onPressed: () => set(status),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.sub, {this.onTap});
  final String label, value, sub;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Expanded(
    child: CardBox(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: T.small),
          Text(value, style: T.title),
          Text(sub, style: T.small),
        ],
      ),
    ),
  );
}

/// Today's counts and the next visits, on top of Clinic Home.
class TodaySection extends ConsumerWidget {
  const TodaySection(this.clinic, {super.key});
  final String clinic;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(todayProvider(clinic))
      .when(
        loading: () => const SkeletonList(count: 2, height: 90),
        error: (e, _) => ErrorView(e, onRetry: () => ref.invalidate(todayProvider(clinic))),
        data: (t) {
          final next = objs(t['next']).map(Visit.fromJson).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Stat(
                    'Appointments today',
                    '${t['total']}',
                    t['closed'] == true ? 'Closed today' : '${t['completed']} completed',
                    onTap: () => context.go('/clinic/calendar'),
                  ),
                  const SizedBox(width: 10),
                  _Stat(
                    'To confirm',
                    '${t['unconfirmed']}',
                    '${t['checked_in']} checked in',
                    onTap: () => context.go('/clinic/calendar'),
                  ),
                ],
              ),
              const Gap(10),
              Row(
                children: [
                  _Stat(
                    'Open tasks',
                    '${t['open_tasks']}',
                    '${t['overdue_tasks']} overdue',
                    onTap: () => context.go('/clinic/tasks'),
                  ),
                  const SizedBox(width: 10),
                  _Stat('No-shows', '${t['no_show']}', 'today'),
                ],
              ),
              const Gap(18),
              SectionTitle(
                'Next appointments',
                trailing: LinkText('Open calendar ›', onTap: () => context.go('/clinic/calendar')),
              ),
              if (next.isEmpty) Text('No more appointments today', style: T.bodyMuted),
              for (final v in next) VisitTile(v, clinic: clinic),
              const Gap(12),
            ],
          );
        },
      );
}

/// The active clinic, or nothing while there is none.
class _InClinic extends ConsumerWidget {
  const _InClinic(this.builder);
  final Widget Function(String id) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(activeClinicProvider);
    return id == null ? const SizedBox.shrink() : builder(id);
  }
}

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  String? _date; // null = today, as the server sees it

  @override
  Widget build(BuildContext context) => _InClinic((id) {
    final key = (clinic: id, date: _date);
    final day = ref.watch(clinicDayProvider(key));
    return TabPage(
      onRefresh: () async => ref.invalidate(clinicDayProvider),
      children: [
        const Heading('Calendar'),
        ...day.when(
          loading: () => [const SkeletonList(count: 4, height: 90)],
          error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(clinicDayProvider(key)))],
          data: (d) {
            final selected = _date ?? d.week.first.date;
            return [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final w in d.week)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Semantics(
                          button: true,
                          selected: w.date == selected,
                          child: Material(
                            color: w.date == selected ? T.soft : T.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(T.radiusInput),
                              side: BorderSide(color: w.date == selected ? T.accent : T.border),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(T.radiusInput),
                              onTap: () => setState(() => _date = w.date),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                child: Column(
                                  children: [
                                    Text(
                                      DateFormat('EEE').format(DateTime.parse(w.date)).toUpperCase(),
                                      style: T.small,
                                    ),
                                    Text('${DateTime.parse(w.date).day}', style: T.cardTitle),
                                    Text('${w.booked} booked', style: T.small),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Gap(14),
              Row(
                children: [
                  Expanded(child: Text(fmtDay(selected), style: T.h3)),
                  Btn.small('Book', icon: 'plus', kind: BtnKind.primary, onPressed: () => _book(id, selected)),
                ],
              ),
              const Gap(12),
              if (d.closed && d.visits.isEmpty)
                const StateView(icon: 'cal', title: 'Closed that day', body: 'Pick another day in the strip above.')
              else if (d.visits.isEmpty)
                const StateView(icon: 'cal', title: 'No appointments'),
              for (final v in d.visits) VisitTile(v, clinic: id),
            ];
          },
        ),
      ],
    );
  });

  Future<void> _book(String clinic, String date) => showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _BookSheet(clinic: clinic, date: date),
  );
}

class _BookSheet extends ConsumerStatefulWidget {
  const _BookSheet({required this.clinic, required this.date});
  final String clinic, date;
  @override
  ConsumerState<_BookSheet> createState() => _BookSheetState();
}

class _BookSheetState extends ConsumerState<_BookSheet> {
  final _type = TextEditingController(text: 'Consultation');
  String? _patient, _dentist, _time, _error;

  @override
  void dispose() {
    _type.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_patient == null || _dentist == null || _time == null) {
      return setState(() => _error = 'Choose the patient, dentist and time.');
    }
    setState(() => _error = null);
    try {
      await ref.read(opsRepoProvider).book(widget.clinic, {
        'patient_id': _patient,
        'dentist_id': _dentist,
        'date': widget.date,
        'time': _time,
        'type': _type.text.trim(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final patients = ref.watch(patientsProvider((clinic: widget.clinic, q: '', flag: ''))).value ?? const <J>[];
    final members = ref.watch(membersProvider(widget.clinic)).value ?? const [];
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(T.pad, 0, T.pad, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Book · ${fmtDay(widget.date)}', style: T.cardTitle),
            const Gap(14),
            SelectField<String>(
              label: 'Patient',
              items: {for (final p in patients) p['id'] as String: p['name'] as String},
              value: _patient,
              onChanged: (v) => setState(() => _patient = v),
            ),
            SelectField<String>(
              label: 'Dentist',
              items: {for (final m in members.where((m) => m.active && m.role != 'receptionist')) m.userId: m.fullName},
              value: _dentist,
              onChanged: (v) => setState(() => _dentist = v),
            ),
            SelectField<String>(
              label: 'Time',
              items: {
                for (var m = 9 * 60; m < 20 * 60; m += 30)
                  '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}': fmtTime(
                    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}',
                  ),
              },
              value: _time,
              onChanged: (v) => setState(() => _time = v),
            ),
            Field(label: 'Visit for', controller: _type, maxLength: 100),
            ErrorBox(_error),
            Btn('Book appointment', busyLabel: 'Booking…', onPressed: _save),
          ],
        ),
      ),
    );
  }
}

const _flags = {
  '': 'All',
  'recall': 'Due for recall',
  'in_treatment': 'Treatment in progress',
  'consent_missing': 'Missing consent',
};

class PatientsScreen extends ConsumerStatefulWidget {
  const PatientsScreen({super.key});
  @override
  ConsumerState<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends ConsumerState<PatientsScreen> {
  final _q = TextEditingController();
  String _flag = '';

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _InClinic((id) {
    final key = (clinic: id, q: _q.text.trim(), flag: _flag);
    final list = ref.watch(patientsProvider(key));
    return TabPage(
      onRefresh: () async => ref.invalidate(patientsProvider),
      children: [
        const Heading('Patients'),
        TextField(
          controller: _q,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search by name, phone or patient ID',
            prefixIcon: Padding(
              padding: EdgeInsets.all(12),
              child: FmdIcon('search', size: 18, color: T.muted),
            ),
          ),
        ),
        const Gap(10),
        Align(
          alignment: Alignment.centerLeft,
          child: Btn.small('New patient', icon: 'plus', kind: BtnKind.primary, onPressed: () => _add(id)),
        ),
        const Gap(10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(key: flag, value: label) in _flags.entries)
              ChoiceChip(
                label: Text(label, style: const TextStyle(fontSize: 12.5, color: T.fg)),
                selected: _flag == flag,
                showCheckmark: false,
                selectedColor: T.soft,
                backgroundColor: T.surface,
                side: BorderSide(color: _flag == flag ? T.accent : T.border),
                shape: const StadiumBorder(),
                onSelected: (_) => setState(() => _flag = flag),
              ),
          ],
        ),
        const Gap(14),
        ...list.when(
          skipLoadingOnReload: true,
          loading: () => [const SkeletonList(count: 5, height: 70)],
          error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(patientsProvider(key)))],
          data: (people) => [
            if (people.isEmpty) const StateView(icon: 'users', title: 'No patients found'),
            for (final p in people)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CardBox(
                  padding: const EdgeInsets.all(14),
                  onTap: () => context.push('/clinic-patient/${p['id']}'),
                  child: Row(
                    children: [
                      Avatar(name: p['name'] as String, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p['name'] as String, style: T.h3),
                            Text(
                              '${p['sex']} · ${p['age']} · ${rules.nationalDisplay(p['phone'] as String)}',
                              style: T.small,
                            ),
                            if (p['treatment'] != null)
                              Padding(padding: const EdgeInsets.only(top: 6), child: Pill(p['treatment'] as String)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  });

  Future<void> _add(String clinic) => showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PatientSheet(clinic),
  );
}

class _PatientSheet extends ConsumerStatefulWidget {
  const _PatientSheet(this.clinic);
  final String clinic;
  @override
  ConsumerState<_PatientSheet> createState() => _PatientSheetState();
}

class _PatientSheetState extends ConsumerState<_PatientSheet> {
  final _name = TextEditingController(), _phone = TextEditingController();
  DateTime? _dob;
  String? _sex, _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return setState(() => _error = 'Enter the patient\'s name');
    final problem = rules.phoneProblem(_phone.text);
    if (problem != null) return setState(() => _error = problem);
    if (_dob == null || _sex == null) return setState(() => _error = 'Add the date of birth and sex.');
    setState(() => _error = null);
    try {
      await ref.read(opsRepoProvider).addPatient(widget.clinic, {
        'name': _name.text.trim(),
        'phone': rules.toPhone(_phone.text),
        'dob': DateFormat('yyyy-MM-dd').format(_dob!),
        'sex': _sex,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(T.pad, 0, T.pad, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New patient', style: T.cardTitle),
          const Gap(14),
          Field(label: 'Full name', controller: _name, maxLength: 200, capitalization: TextCapitalization.words),
          PhoneField(controller: _phone),
          const FieldLabel('Date of birth'),
          Btn.small(
            _dob == null ? 'Choose' : DateFormat('d MMM y').format(_dob!),
            icon: 'cal',
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
                initialDate: DateTime(1990),
              );
              if (d != null) setState(() => _dob = d);
            },
          ),
          const Gap(14),
          SelectField<String>(
            label: 'Sex',
            items: const {'F': 'Female', 'M': 'Male', 'O': 'Other'},
            value: _sex,
            onChanged: (v) => setState(() => _sex = v),
          ),
          ErrorBox(_error),
          Btn('Add patient', busyLabel: 'Saving…', onPressed: _save),
        ],
      ),
    ),
  );
}

class PatientScreen extends ConsumerStatefulWidget {
  const PatientScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<PatientScreen> createState() => _PatientScreenState();
}

class _PatientScreenState extends ConsumerState<PatientScreen> {
  final _note = TextEditingController();
  int _tab = 0;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _InClinic((clinic) {
    final key = (clinic: clinic, id: widget.id);
    final r = ref.watch(patientProvider(key));
    return PushedPage(
      title: 'Patients',
      onBack: () => context.canPop() ? context.pop() : context.go('/clinic/patients'),
      children: r.when(
        skipLoadingOnReload: true,
        loading: () => [const SkeletonList(count: 3, height: 120)],
        error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(patientProvider(key)))],
        data: (p) {
          final notes = p['notes'] == null ? null : objs(p['notes']);
          return [
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Avatar(name: p['name'] as String),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p['name'] as String, style: T.cardTitle),
                            Text(p['pid'] as String, style: T.small),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Gap(10),
                  InfoRow('Age · sex', '${p['age']} · ${p['sex']}'),
                  InfoRow('Phone', p['phone'] as String),
                  InfoRow('Language', p['language'] as String?),
                  InfoRow('Address', p['address'] as String?),
                  InfoRow('Referred by', p['referred_by'] as String?),
                  if (objs(p['consents']).isNotEmpty) ...[
                    const Gap(8),
                    Text('Consent', style: T.h3),
                    const Gap(8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in objs(p['consents']))
                          Pill(c['label'] as String, color: c['ok'] == true ? T.ok : T.warning),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Gap(12),
            for (final a in strs(p['alerts'])) Notice(a, color: T.warning, icon: 'alert'),
            Segmented(tabs: const ['Timeline', 'Notes'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
            const Gap(12),
            if (_tab == 0) ...[
              if (objs(p['timeline']).isEmpty) const StateView(icon: 'clock', title: 'No visits yet'),
              for (final t in objs(p['timeline']))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(fmtDay(t['date'] as String), style: T.small),
                        Text(t['title'] as String, style: T.h3),
                        if ((t['detail'] as String).isNotEmpty) Text(t['detail'] as String, style: T.bodyMuted),
                      ],
                    ),
                  ),
                ),
            ] else if (notes == null)
              const StateView(
                icon: 'lock',
                title: 'Clinical notes are private',
                body: 'Only owners and dentists can see them.',
              )
            else ...[
              Field(label: 'Add a note', controller: _note, maxLength: 2000, maxLines: 4),
              ErrorBox(_error),
              Btn.small(
                'Save note',
                kind: BtnKind.primary,
                busyLabel: 'Saving…',
                onPressed: () async {
                  setState(() => _error = null);
                  try {
                    await ref.read(opsRepoProvider).addNote(clinic, widget.id, _note.text);
                    _note.clear();
                  } catch (e) {
                    if (mounted) setState(() => _error = ApiError.from(e).message);
                  }
                },
              ),
              const Gap(12),
              for (final n in notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${fmtDay(n['date'] as String)} · ${n['by']}', style: T.small),
                        const Gap(4),
                        Text(n['text'] as String, style: T.body),
                      ],
                    ),
                  ),
                ),
            ],
          ];
        },
      ),
    );
  });
}

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});
  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  final _new = TextEditingController();
  bool _mine = false;
  String? _error;

  @override
  void dispose() {
    _new.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _error = null);
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => _InClinic((id) {
    final me = ref.watch(sessionProvider).value?.fullName;
    final r = ref.watch(tasksProvider(id));
    return TabPage(
      onRefresh: () async => ref.invalidate(tasksProvider(id)),
      children: [
        const Heading('Tasks'),
        Segmented(
          tabs: const ['Everyone', 'Mine'],
          index: _mine ? 1 : 0,
          onChanged: (i) => setState(() => _mine = i == 1),
        ),
        const Gap(14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _new,
                maxLength: 200,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                decoration: const InputDecoration(counterText: '', hintText: 'New task'),
              ),
            ),
            const SizedBox(width: 8),
            Btn.small(
              'Add',
              icon: 'plus',
              kind: BtnKind.primary,
              onPressed: () => _run(() async {
                await ref.read(opsRepoProvider).addTask(id, _new.text);
                _new.clear();
              }),
            ),
          ],
        ),
        const Gap(10),
        ErrorBox(_error),
        ...r.when(
          skipLoadingOnReload: true,
          loading: () => [const SkeletonList(count: 4, height: 60)],
          error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(tasksProvider(id)))],
          data: (tasks) {
            final shown = tasks.where((t) => !_mine || t['assignee'] == me).toList();
            return [
              if (shown.isEmpty) const StateView(icon: 'check', title: 'No tasks'),
              if (shown.isNotEmpty)
                CardBox(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      for (final t in shown)
                        CheckboxListTile(
                          controlAffinity: ListTileControlAffinity.leading,
                          value: t['done'] == true,
                          onChanged: (v) =>
                              _run(() => ref.read(opsRepoProvider).setTask(id, t['id'] as String, v ?? false)),
                          title: Text(
                            t['title'] as String,
                            style: t['done'] == true
                                ? T.bodyMuted.copyWith(decoration: TextDecoration.lineThrough)
                                : T.body,
                          ),
                          subtitle: Text(t['assignee'] as String, style: T.small),
                          secondary: t['done'] == true
                              ? null
                              : Pill(
                                  const {'overdue': 'Overdue', 'today': 'Today'}[t['due']] ?? 'This week',
                                  color: t['due'] == 'overdue'
                                      ? T.error
                                      : t['due'] == 'today'
                                      ? T.warning
                                      : T.muted,
                                ),
                        ),
                    ],
                  ),
                ),
            ];
          },
        ),
      ],
    );
  });
}
