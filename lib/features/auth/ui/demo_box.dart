// Shown only in demo builds (FMD_DATA=demo): ways into every part of the app without a backend.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/demo/demo_backend.dart';
import '../../../core/state.dart';
import '../../../core/widgets/ui.dart';

const _accounts = [
  ('9000000001', 'Patient'),
  ('9000000002', 'Verified dentist'),
  ('9000000003', 'Clinic owner'),
  ('9000000004', 'New dentist'),
  ('9000000005', 'Patient, no email'),
  ('9000000006', 'Under review'),
  ('9000000007', 'Needs more info'),
  ('9000000008', 'Rejected'),
  ('9000000009', 'Receptionist'),
];

class DemoAccounts extends StatelessWidget {
  const DemoAccounts({super.key, required this.onPick});
  final void Function(String mobile, String password) onPick;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Demo accounts', style: T.h3),
          const Gap(4),
          Text('Tap one to fill the form. Password Demo@1234, OTP 123456. Nothing leaves your phone.', style: T.small),
          const Gap(10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (mobile, label) in _accounts)
                ActionChip(
                  label: Text(label, style: const TextStyle(fontSize: 12.5)),
                  backgroundColor: T.surface2,
                  side: BorderSide.none,
                  onPressed: () => onPick(mobile, 'Demo@1234'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Welcome screen: the seeded clinic invite, and a fresh start.
class DemoLinks extends ConsumerWidget {
  const DemoLinks({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Wrap(
    spacing: 18,
    children: [
      LinkText('Demo: open a clinic invite', onTap: () => context.push('/invite/demo-invite-smile-studio')),
      LinkText(
        'Reset demo data',
        onTap: () async {
          final adapter = ref.read(apiProvider).dio.httpClientAdapter;
          if (adapter is! DemoBackend) return;
          final ok = await confirm(
            context,
            title: 'Reset demo data',
            body: 'Undo every change made in the demo?',
            ok: 'Reset',
          );
          if (!ok) return;
          await adapter.reset();
          await ref.read(apiProvider).clearSession();
          if (context.mounted) toast(context, 'Demo data reset.');
        },
      ),
    ],
  );
}
