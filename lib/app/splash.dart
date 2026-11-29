import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/state.dart';
import '../core/widgets/ui.dart';

/// Shown while GET /auth/me restores the session; offers a retry when it can't.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/img/logo-mascot.webp', height: 140, semanticLabel: 'FindMyDentist'),
                const Gap(28),
                if (s.hasError)
                  ErrorView(s.error!, onRetry: () => ref.invalidate(sessionProvider))
                else
                  const SizedBox(width: 120, child: ProgressBar(.6)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
