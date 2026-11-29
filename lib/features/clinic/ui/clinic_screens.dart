import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/format.dart';
import '../../../core/models/clinic.dart';
import '../../../core/models/json.dart';
import '../../../core/rules/rules.dart' as rules;
import '../../../core/state.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
import '../../../shells/app_switcher.dart';
import '../../account/ui/security_widgets.dart';
import '../../auth/ui/auth_screens.dart' show fillOut;
import '../../booking/ui/schedule_editor.dart';
import '../../clinic_ops/data/ops_repository.dart';
import '../../clinic_ops/ui/ops_screens.dart';
import '../../notifications/ui/notifications_screen.dart';
import '../data/clinic_repository.dart';

class _Product extends StatelessWidget {
  const _Product();
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: 'FindMyDentist ',
      style: T.h3,
      children: [
        TextSpan(
          text: 'Clinic OS',
          style: T.h3.copyWith(color: T.accent),
        ),
      ],
    ),
  );
}

/// Gate order: verified email (C1) → no clinics (C2) → one opens it; several → C3.
class ClinicGate extends ConsumerWidget {
  const ClinicGate({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider).value;
    if (me == null) return const SizedBox.shrink();
    if (!me.emailVerified) return const ClinicEmailGate();
    if (me.workspaces.isEmpty) return const RegisterClinicScreen();
    if (me.workspaces.length == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(activeClinicProvider.notifier).open(me.workspaces.first.clinicId);
        if (context.mounted) context.go('/clinic/home');
      });
      return const Scaffold(
        body: Center(child: SizedBox(width: 120, child: ProgressBar(.6))),
      );
    }
    return const ChooseWorkspaceScreen();
  }
}

/// C1.
class ClinicEmailGate extends ConsumerWidget {
  const ClinicEmailGate({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verified = ref.watch(sessionProvider).value?.emailVerified ?? false;
    if (verified) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.mounted ? context.go('/clinic') : null);
    }
    return PushedPage(
      title: '',
      onBack: () => context.go('/home'),
      children: [
        const _Product(),
        const Gap(14),
        const Heading(
          'Add your work email',
          sub: 'Clinic OS uses a verified email as your work identity. Add and verify yours to continue.',
        ),
        const CardBox(child: EmailSettings()),
      ],
    );
  }
}

/// The clinic form (register and edit).
class _ClinicForm extends ConsumerStatefulWidget {
  const _ClinicForm({super.key, this.clinic});
  final Clinic? clinic;
  @override
  ConsumerState<_ClinicForm> createState() => _ClinicFormState();
}

class _ClinicFormState extends ConsumerState<_ClinicForm> {
  late final _me = ref.read(sessionProvider).value!;
  late final _name = TextEditingController(text: widget.clinic?.name ?? '');
  late final _city = TextEditingController(text: widget.clinic?.city ?? _me.city ?? '');
  late final _phone = TextEditingController(text: rules.nationalDisplay(widget.clinic?.phone ?? _me.phone));
  late final _email = TextEditingController(text: widget.clinic?.email ?? '');
  late final _gstin = TextEditingController(text: widget.clinic?.gstin ?? '');
  String? _error;
  bool _saved = false;

  bool get _new => widget.clinic == null;

  @override
  void dispose() {
    for (final c in [_name, _city, _phone, _email, _gstin]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    for (final (c, l) in [(_name, 'Clinic name'), (_city, 'City'), (_phone, 'Clinic phone')]) {
      if (c.text.trim().isEmpty) return setState(() => _error = fillOut(l));
    }
    final gstin = _gstin.text.trim();
    final email = _email.text.trim().toLowerCase();
    if (gstin.isNotEmpty && !RegExp(r'^[0-9]{2}[A-Za-z0-9]{13}$').hasMatch(gstin)) {
      return setState(() => _error = 'Please match the requested format: 15-character GSTIN, e.g. 23ABCDE1234F1Z5.');
    }
    if (email.isNotEmpty && rules.emailProblem(email) != null) {
      return setState(() => _error = rules.emailProblem(email));
    }
    final problem = rules.phoneProblem(_phone.text);
    if (problem != null) return setState(() => _error = problem);
    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'city': _city.text.trim(),
      'phone': rules.toPhone(_phone.text),
      'email': email.isEmpty ? null : email,
      'gstin': gstin.isEmpty ? null : gstin.toUpperCase(),
    };
    setState(() {
      _error = null;
      _saved = false;
    });
    final repo = ref.read(clinicRepoProvider);
    try {
      if (_new) {
        final c = await repo.create(body);
        await ref.read(sessionProvider.notifier).reload();
        ref.read(activeClinicProvider.notifier).open(c.id);
        if (mounted) context.go('/clinic/home');
      } else {
        await repo.update(widget.clinic!.id, body);
        ref.invalidate(membershipProvider(widget.clinic!.id));
        await ref.read(sessionProvider.notifier).reload(); // the workspace name may have changed
        if (mounted) setState(() => _saved = true);
      }
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Field(label: 'Clinic name', controller: _name, maxLength: 200, capitalization: TextCapitalization.words),
      Field(label: 'City', controller: _city, maxLength: 100, capitalization: TextCapitalization.words),
      PhoneField(controller: _phone, label: 'Clinic phone'),
      Field(
        label: 'Clinic email',
        optional: true,
        controller: _email,
        keyboard: TextInputType.emailAddress,
        maxLength: 320,
      ),
      const FieldLabel('GSTIN', optional: true, optionalText: '(if registered)'),
      Field(
        label: '',
        controller: _gstin,
        maxLength: 15,
        hint: '15 characters, e.g. 23ABCDE1234F1Z5',
        capitalization: TextCapitalization.characters,
        formatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]'))],
      ),
      ErrorBox(_error),
      if (_saved) const Notice('Saved.', color: T.ok, icon: 'check'),
      Btn(_new ? 'Register clinic' : 'Save changes', busyLabel: 'Saving…', small: !_new, onPressed: _save),
    ],
  );
}

/// C2.
class RegisterClinicScreen extends ConsumerWidget {
  const RegisterClinicScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verified = ref.watch(sessionProvider).value?.emailVerified ?? false;
    if (!verified) return const ClinicEmailGate();
    return PushedPage(
      title: '',
      children: const [
        Heading(
          'Register your clinic',
          sub:
              "This creates your clinic's workspace in Clinic OS, and you become its owner. You can invite your dentists "
              'and front desk next. Branches and timings come later in settings.',
        ),
        _ClinicForm(),
      ],
    );
  }
}

/// C3.
class ChooseWorkspaceScreen extends ConsumerWidget {
  const ChooseWorkspaceScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider).value;
    if (me == null) return const SizedBox.shrink();
    return PushedPage(
      title: '',
      onBack: () => context.go('/home'),
      children: [
        const _Product(),
        const Gap(14),
        const Heading('Choose a workspace'),
        for (final w in me.workspaces)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CardBox(
              onTap: () {
                ref.read(activeClinicProvider.notifier).open(w.clinicId);
                context.go('/clinic/home');
              },
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(w.clinicName, style: T.h3),
                        Text(roleLabels[w.role] ?? w.role, style: T.small),
                      ],
                    ),
                  ),
                  const FmdIcon('chev', size: 18, color: T.muted),
                ],
              ),
            ),
          ),
        LinkText('Register another clinic', onTap: () => context.push('/clinic/register')),
      ],
    );
  }
}

/// Holds the chosen workspace for the three Clinic OS tabs; a non-member (404) sees "not allowed".
class ClinicShell extends ConsumerWidget {
  const ClinicShell({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(activeClinicProvider);
    final me = ref.watch(sessionProvider).value;
    if (id == null || me == null) return const SizedBox.shrink();
    if (!me.emailVerified) return const ClinicEmailGate();
    final m = ref.watch(membershipProvider(id));
    if (m.hasError && !m.hasValue) {
      final e = ApiError.from(m.error!);
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: e.notFound
                ? StateView(
                    icon: 'lock',
                    title: "You don't have access to this clinic",
                    body: 'You may have been removed from it, or the link is for another account.',
                    action: Btn.small(
                      'Back to FMD Main',
                      kind: BtnKind.primary,
                      onPressed: () {
                        ref.read(activeClinicProvider.notifier).open(null);
                        context.go('/home');
                      },
                    ),
                  )
                : ErrorView(e, onRetry: () => ref.invalidate(membershipProvider(id))),
          ),
        ),
      );
    }
    return child;
  }
}

/// Membership of the active clinic, or a loading/error view in [builder]'s place.
Widget _withMembership(WidgetRef ref, Widget Function(Membership m) builder) {
  final id = ref.watch(activeClinicProvider);
  if (id == null) return const SizedBox.shrink();
  return ref
      .watch(membershipProvider(id))
      .when(
        loading: () => const TabPage(children: [SkeletonList(count: 3, height: 120)]),
        error: (e, _) => TabPage(children: [ErrorView(e, onRetry: () => ref.invalidate(membershipProvider(id)))]),
        data: builder,
      );
}

/// C4 Home.
class ClinicHomeScreen extends ConsumerWidget {
  const ClinicHomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => _withMembership(ref, (m) {
    final k = m.clinic;
    final members = ref.watch(membersProvider(k.id));
    final invites = m.owner ? ref.watch(invitesProvider(k.id)).value ?? const [] : const <Invite>[];
    final active = members.value?.where((x) => x.active).length;
    final checklist = [
      (true, 'Register your clinic', null),
      (k.gstin != null, 'Add your GSTIN (if registered)', '/clinic/settings'),
      ((active ?? 0) > 1 || invites.isNotEmpty, 'Invite your dentists and front desk', '/clinic/staff'),
    ];
    final done = checklist.where((c) => c.$1).length;
    return TabPage(
      onRefresh: () async {
        ref
          ..invalidate(todayProvider(k.id))
          ..invalidate(membershipProvider(k.id))
          ..invalidate(membersProvider(k.id))
          ..invalidate(invitesProvider(k.id));
      },
      children: [
        const Row(
          children: [
            Expanded(child: _Product()),
            AppSwitcherButton(),
            if (Config.demo) ...[SizedBox(width: 8), NotificationBell()],
          ],
        ),
        const Gap(18),
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: T.soft, borderRadius: BorderRadius.circular(16)),
              alignment: Alignment.center,
              child: Text(
                k.initials,
                style: const TextStyle(color: T.accent, fontWeight: FontWeight.w800, fontSize: 20),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(k.name, style: T.cardTitle)),
                  Text([k.city, k.phone, k.email].whereType<String>().join(' · '), style: T.small),
                ],
              ),
            ),
            Pill(roleLabels[m.role]!, color: T.info),
          ],
        ),
        const Gap(18),
        if (Config.demo) TodaySection(k.id),
        if (Config.demo) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Btn.small('Billing', icon: 'rupee', onPressed: () => context.push('/clinic-billing')),
              if (m.owner) Btn.small('Reports', icon: 'spark', onPressed: () => context.push('/clinic-reports')),
              if (m.owner) Btn.small('Jobs', icon: 'brief', onPressed: () => context.push('/jobs')),
              if (m.owner) Btn.small('Suppliers', icon: 'folder', onPressed: () => context.push('/suppliers')),
            ],
          ),
          const Gap(12),
        ],
        if (Config.demo && m.role != 'receptionist') ...[
          CardBox(
            onTap: () => context.push('/clinic-shared'),
            child: Row(
              children: [
                const FmdIcon('folder', size: 22, color: T.accent),
                const SizedBox(width: 12),
                Expanded(child: Text('Records shared with us', style: T.h3)),
                const FmdIcon('chev', size: 18, color: T.muted),
              ],
            ),
          ),
          const Gap(12),
        ],
        if (m.owner) ...[
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Set up your clinic', style: T.h3)),
                    Text('$done of ${checklist.length} done', style: T.small),
                  ],
                ),
                const Gap(8),
                ProgressBar(done / checklist.length),
                const Gap(8),
                for (final (ok, label, to) in checklist)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(color: ok ? T.tint(T.ok) : T.surface2, shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: ok ? const FmdIcon('check', size: 12, color: T.ok) : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            label,
                            style: ok ? T.bodyMuted.copyWith(decoration: TextDecoration.lineThrough) : T.body,
                          ),
                        ),
                        if (!ok && to != null) LinkText('Start →', onTap: () => context.go(to)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Gap(12),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CardBox(
                onTap: () => context.go('/clinic/staff'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Team', style: T.small),
                    Text(active?.toString() ?? '–', style: T.title),
                    Text('active member${active == 1 ? '' : 's'} · View staff →', style: T.small),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CardBox(
                onTap: () => context.go('/clinic/settings'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Clinic details', style: T.small),
                    const Gap(6),
                    Text(
                      k.gstin != null ? 'GSTIN ${k.gstin}' : 'No GSTIN added',
                      style: T.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const Gap(6),
                    Text('Open settings →', style: T.small.copyWith(color: T.accent)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  });
}

/// C5 Staff.
class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});
  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  final _email = TextEditingController();
  String _role = 'receptionist';
  String? _error, _inviteError;
  Invite? _created;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _member(String clinicId, Member x, J body) async {
    setState(() => _error = null);
    try {
      await ref.read(clinicRepoProvider).updateMember(clinicId, x.userId, body);
      ref.invalidate(membersProvider(clinicId));
      if (x.userId == ref.read(sessionProvider).value!.id) {
        ref.invalidate(membershipProvider(clinicId)); // my own role changed
        await ref.read(sessionProvider.notifier).reload();
      }
    } catch (e) {
      setState(() => _error = ApiError.from(e).message);
    }
  }

  Future<void> _invite(String clinicId) async {
    final email = _email.text.trim().toLowerCase();
    if (email.isEmpty) return setState(() => _inviteError = fillOut('Email address'));
    final problem = rules.emailProblem(email);
    if (problem != null) return setState(() => _inviteError = problem);
    setState(() => _inviteError = null);
    try {
      final inv = await ref.read(clinicRepoProvider).invite(clinicId, email, _role);
      ref.invalidate(invitesProvider(clinicId));
      setState(() {
        _created = inv;
        _email.clear();
      });
    } catch (e) {
      setState(() => _inviteError = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => _withMembership(ref, (m) {
    final id = m.clinic.id;
    final meId = ref.watch(sessionProvider).value!.id;
    final members = ref.watch(membersProvider(id));
    return TabPage(
      onRefresh: () async => ref
        ..invalidate(membersProvider(id))
        ..invalidate(invitesProvider(id)),
      children: [
        const Heading('Staff'),
        ErrorBox(_error),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Team'),
              ...members.when(
                loading: () => [const Skeleton(height: 52), const Gap(8), const Skeleton(height: 52)],
                error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(membersProvider(id)))],
                data: (list) => [
                  for (final x in list)
                    Opacity(
                      opacity: x.active ? 1 : .55,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                text: x.fullName,
                                style: T.body.copyWith(fontWeight: FontWeight.w600),
                                children: [if (x.userId == meId) TextSpan(text: ' (you)', style: T.bodyMuted)],
                              ),
                            ),
                            Text([x.phone, x.email].whereType<String>().join(' · '), style: T.small),
                            const Gap(6),
                            if (m.owner)
                              Row(
                                children: [
                                  Expanded(
                                    child: SelectField<String>(
                                      key: ValueKey('${x.userId}-${x.role}'),
                                      label: 'Role for ${x.fullName}',
                                      items: roleLabels,
                                      value: x.role,
                                      onChanged: (r) => r == null || r == x.role ? null : _member(id, x, {'role': r}),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Btn.small(
                                    x.active ? 'Deactivate' : 'Reactivate',
                                    busyLabel: 'Saving…',
                                    onPressed: () => _member(id, x, {'status': x.active ? 'deactivated' : 'active'}),
                                  ),
                                ],
                              )
                            else
                              Text('${roleLabels[x.role]}${x.active ? '' : ' · deactivated'}', style: T.small),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (m.owner) ...[
          const Gap(12),
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The web says "this mobile number"; invites go by email (docs/03 C5).
                const SectionTitle(
                  'Invite staff',
                  sub: 'They sign in or create an FMD account, then accept. Links expire in 7 days.',
                ),
                Field(
                  label: 'Email address',
                  controller: _email,
                  hint: 'name@example.com',
                  keyboard: TextInputType.emailAddress,
                  maxLength: 320,
                ),
                SelectField<String>(
                  label: 'Role',
                  items: const {'receptionist': 'Receptionist', 'dentist': 'Dentist', 'owner': 'Owner'},
                  value: _role,
                  onChanged: (r) => setState(() => _role = r ?? 'receptionist'),
                ),
                ErrorBox(_inviteError),
                Btn.small(
                  'Create invite link',
                  kind: BtnKind.primary,
                  busyLabel: 'Creating…',
                  onPressed: () => _invite(id),
                ),
                if (_created?.url != null) ...[
                  const Gap(12),
                  Notice(
                    "We've emailed this invite to ${_created!.email}. You can also copy the link below — it is shown only once.",
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: SelectableText(_created!.url!, style: T.small.copyWith(color: T.fg)),
                          ),
                          Btn.small(
                            'Copy',
                            icon: 'copy',
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _created!.url!));
                              toast(context, 'Copied');
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                ...ref
                    .watch(invitesProvider(id))
                    .when(
                      loading: () => const [],
                      error: (e, _) => [ErrorView(e, onRetry: () => ref.invalidate(invitesProvider(id)))],
                      data: (list) => [
                        if (list.isNotEmpty) ...[
                          const Gap(16),
                          Text('Pending invites', style: T.h3),
                          for (final i in list)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(
                                        text: '${i.email} · ${roleLabels[i.role]}',
                                        style: T.body,
                                        children: [
                                          TextSpan(text: ' · expires ${fmtDate(i.expiresAt)}', style: T.small),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Btn.small(
                                    'Revoke',
                                    busyLabel: 'Revoking…',
                                    onPressed: () async {
                                      try {
                                        await ref.read(clinicRepoProvider).revoke(id, i.id);
                                        if (_created?.id == i.id) setState(() => _created = null);
                                        ref.invalidate(invitesProvider(id));
                                      } catch (e) {
                                        setState(() => _inviteError = ApiError.from(e).message);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  });
}

/// C6 Settings.
class ClinicSettingsScreen extends ConsumerWidget {
  const ClinicSettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => _withMembership(ref, (m) {
    final k = m.clinic;
    return TabPage(
      children: [
        const Heading('Clinic settings'),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Clinic details'),
              if (m.owner)
                _ClinicForm(key: ValueKey(k.id), clinic: k)
              else ...[
                InfoRow('Name', k.name),
                InfoRow('City', k.city),
                InfoRow('Phone', k.phone),
                InfoRow('Email', k.email ?? '—'),
                InfoRow('GSTIN', k.gstin ?? '—'),
              ],
            ],
          ),
        ),
        if (Config.demo) ...[
          const Gap(12),
          ScheduleCard(key: ValueKey('hours-${k.id}'), clinicId: k.id, owner: m.owner),
        ],
        const Gap(12),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Login & security'),
              const EmailSettings(),
              const Gap(12),
              const Divider(),
              const Gap(12),
              Text('Two-factor authentication', style: T.h3),
              const Gap(8),
              const MfaSettings(),
            ],
          ),
        ),
        const Gap(16),
        Btn.secondary(
          'Sign out',
          icon: 'out',
          busyLabel: 'Signing out…',
          onPressed: () async {
            await ref.read(sessionProvider.notifier).signOut();
            if (context.mounted) context.go('/welcome');
          },
        ),
      ],
    );
  });
}
