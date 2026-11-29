// Shown only in demo builds (FMD_DATA=demo): one tap into any demo account.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/demo/demo_backend.dart';
import '../../../core/state.dart';
import '../../../core/widgets/ui.dart';
import '../data/auth_repository.dart';

const _accounts = [
  ('9000000001', 'Patient', 'Priya Sharma'),
  ('9000000002', 'Verified dentist', 'Dr. Karthik Iyer'),
  ('9000000003', 'Clinic owner', 'Dr. Ananya Rao'),
  ('9000000004', 'New dentist', 'Dr. Meera Nair, not verified yet'),
  ('9000000009', 'Receptionist', 'Kavitha Shetty'),
  ('9000000005', 'Dental student', 'Rhea Kapoor, FMD Scholar'),
  ('9000000010', 'Dental company', 'Demo Dental Supplies'),
  ('9000000006', 'Dentist under review', 'Dr. Kavya Reddy'),
  ('9000000007', 'Dentist asked for more', 'Dr. Farah Khan'),
  ('9000000008', 'Dentist rejected', 'Dr. Rohan Mehta'),
];

/// "Demo login" button: a sheet of accounts, each signing in directly.
class DemoLoginButton extends ConsumerWidget {
  const DemoLoginButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      Btn.secondary('Demo login', icon: 'user', onPressed: () => _open(context, ref));

  Future<void> _open(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) {
      Future<void> signIn(String mobile) async {
        try {
          final challenge = await ref.read(authRepoProvider).loginWithPassword(mobile, 'Demo@1234');
          if (challenge != null) await ref.read(authRepoProvider).verifyMfa(challenge, '123456');
          ref.read(pendingInviteProvider.notifier).set(null);
          if (sheet.mounted) Navigator.pop(sheet);
          await ref.read(sessionProvider.notifier).reload(); // the router takes it from here
        } catch (e) {
          // A password changed inside the demo, for example.
          if (sheet.mounted) Navigator.pop(sheet);
          if (context.mounted) toast(context, ApiError.from(e).message);
        }
      }

      Future<void> reset() async {
        final adapter = ref.read(apiProvider).dio.httpClientAdapter;
        if (adapter is! DemoBackend) return;
        await adapter.reset();
        await ref.read(apiProvider).clearSession();
        if (sheet.mounted) Navigator.pop(sheet);
        if (context.mounted) toast(context, 'Demo data reset.');
      }

      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .8),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(T.pad, 0, T.pad, 16),
            children: [
              Text('Demo login', style: T.cardTitle),
              const Gap(4),
              Text('Tap an account to sign in. Everything is made up and stays on this phone.', style: T.small),
              const Gap(10),
              for (final (mobile, role, name) in _accounts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(role, style: T.h3),
                  subtitle: Text(name, style: T.small),
                  trailing: const FmdIcon('chev', size: 18, color: T.muted),
                  onTap: () => signIn(mobile),
                ),
              LinkText('Reset demo data', onTap: reset),
            ],
          ),
        ),
      );
    },
  );
}
