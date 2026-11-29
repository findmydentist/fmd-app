import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config.dart';
import '../../app/theme/tokens.dart';
import '../../core/models/me.dart';
import '../../core/state.dart';
import '../../core/widgets/scaffolds.dart';
import '../../core/widgets/ui.dart';
import '../../shells/app_switcher.dart';
import '../notifications/ui/notifications_screen.dart';
import '../verification/data/verification_repository.dart';
import '../verification/ui/verification_banner.dart';

const _statusHint = {
  'unverified': 'Submit your registration and qualifications for review to get verified.',
  'pending': 'Our verification team is checking your documents. This usually takes 2 working days.',
  'verified': 'We confirmed your registration with your State Dental Council.',
  'rejected': "We couldn't confirm your details. See the reason and resubmit.",
};

/// B1 Home.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider).value;
    if (me == null) return const SizedBox.shrink();
    final dp = me.dentistProfile;
    final ws = me.workspaces.length;
    return TabPage(
      onRefresh: () async {
        await ref.read(sessionProvider.notifier).reload();
        if (dp != null) ref.invalidate(verificationProvider);
      },
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppSwitcherButton(),
            if (Config.demo) ...[SizedBox(width: 8), _ChatButton(), SizedBox(width: 8), NotificationBell()],
          ],
        ),
        const Gap(8),
        const VerificationBanner(),
        const Eyebrow('FMD Main'),
        const Gap(6),
        Semantics(header: true, child: Text('Hello, ${me.firstName} 👋', style: T.title)),
        const Gap(8),
        Text(
          dp != null
              ? 'Your FMD dentist account: your verification, registration and clinics in one place.'
              // Booking and records don't exist yet: their half of the web's line is dropped.
              : 'Find trusted dentists near you.',
          style: T.bodyMuted.copyWith(fontSize: 14),
        ),
        const Gap(12),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(color: T.surface2, borderRadius: BorderRadius.circular(999)),
            child: Text(
              [me.phone, me.email, me.city].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
              style: T.small.copyWith(color: T.fg),
            ),
          ),
        ),
        const Gap(20),
        if (dp == null)
          _Card(
            icon: 'smile',
            title: 'Are you a dentist?',
            body:
                'Create your dentist profile and get your registration verified to appear to patients with a '
                '“Registration verified” badge.',
            actions: [
              Btn.small(
                'Create dentist profile',
                kind: BtnKind.primary,
                onPressed: () => context.push('/dentist/join'),
              ),
            ],
          )
        else
          _dentistCard(context, dp),
        if (Config.demo && me.raw['account_kind'] == 'student') ...[
          const Gap(12),
          _Card(
            icon: 'spark',
            title: 'FMD Scholar',
            body: 'Notes, flashcards, quizzes and viva practice by topic.',
            actions: [Btn.small('Open FMD Scholar', kind: BtnKind.primary, onPressed: () => context.push('/scholar'))],
          ),
        ],
        if (Config.demo && me.raw['account_kind'] == 'company') ...[
          const Gap(12),
          _Card(
            icon: 'brief',
            title: (me.raw['company'] as Map?)?['name'] as String? ?? 'Your company',
            body: 'Your company page, products for clinics, quote requests and jobs.',
            actions: [Btn.small('Open company page', kind: BtnKind.primary, onPressed: () => context.push('/company'))],
          ),
        ],
        if (Config.demo) ...[
          const Gap(12),
          _Card(
            icon: 'cal',
            title: 'Appointments',
            body: 'Book a visit with a verified dentist and follow its status.',
            actions: [Btn.small('My appointments', onPressed: () => context.go('/appointments'))],
          ),
        ],
        if (Config.demo) ...[
          const Gap(12),
          _Card(
            icon: 'folder',
            title: 'Health records',
            body: 'Your X-rays, reports and prescriptions. Private unless you share them.',
            actions: [Btn.small('Open records', onPressed: () => context.go('/records'))],
          ),
        ],
        if (Config.demo) ...[
          const Gap(12),
          _Card(
            icon: 'brief',
            title: 'FMD Jobs',
            body: 'Careers in dentistry. Every listing is free.',
            actions: [
              Btn.small('Browse jobs', onPressed: () => context.push('/jobs')),
              Btn.small('Membership', onPressed: () => context.push('/membership')),
            ],
          ),
        ],
        if (ws > 0) ...[
          const Gap(12),
          _Card(
            icon: 'home',
            title: 'FMD Clinic OS',
            body: 'You have access to $ws clinic workspace${ws > 1 ? 's' : ''}.',
            actions: [
              Btn.small('Open Clinic OS', kind: BtnKind.primary, onPressed: () => context.go('/clinic')),
              Btn.small('Register another clinic', onPressed: () => context.push('/clinic/register')),
            ],
          ),
        ],
      ],
    );
  }

  Widget _dentistCard(BuildContext context, DentistProfile dp) {
    final mustVerify = dp.verificationStatus == 'unverified' || dp.verificationStatus == 'rejected';
    return _Card(
      icon: 'smile',
      title: 'Dentist profile',
      badge: statusBadge(dp.verificationStatus),
      lines: [
        dp.council != null ? '${dp.councilName} · Reg. no. ${dp.registrationNo}' : 'Council registration not added yet',
        if (dp.specialties.isNotEmpty) dp.specialties.join(' · '),
        _statusHint[dp.verificationStatus] ?? '',
      ],
      actions: [
        Btn.small(
          mustVerify ? 'Verify yourself as a dentist' : 'View verification',
          kind: BtnKind.primary,
          onPressed: () => context.go('/verify'),
        ),
        if (dp.council != null) Btn.small('Edit registration', onPressed: () => context.push('/profile/registration')),
        if (Config.demo) Btn.small('My profile', onPressed: () => context.go('/profile')),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.title,
    this.body,
    this.lines = const [],
    this.badge,
    required this.actions,
  });
  final String icon, title;
  final String? body;
  final List<String> lines;
  final Widget? badge;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => CardBox(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: T.soft, borderRadius: BorderRadius.circular(T.radiusSm)),
          alignment: Alignment.center,
          child: FmdIcon(icon, size: 22, color: T.accent),
        ),
        const Gap(12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(title, style: T.h3.copyWith(fontSize: 16)),
            ?badge,
          ],
        ),
        if (body != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(body!, style: T.bodyMuted),
          ),
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(l, style: T.bodyMuted),
          ),
        const Gap(14),
        Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    ),
  );
}

class _ChatButton extends StatelessWidget {
  const _ChatButton();
  @override
  Widget build(BuildContext context) => RoundIconButton('chat', label: 'Chats', onTap: () => context.push('/chats'));
}
