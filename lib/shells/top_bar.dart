import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../core/state.dart';
import '../core/widgets/ui.dart';
import 'app_switcher.dart';

/// The website's phone header: logo left, menu right (switch between FMD Main and clinic workspaces).
class TopBar extends ConsumerWidget {
  const TopBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(sessionProvider).value != null;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
      decoration: BoxDecoration(
        color: T.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: T.border),
      ),
      child: Row(
        children: [
          Image.asset('assets/img/logo-fmd.webp', height: 32, semanticLabel: 'FindMyDentist'),
          const Spacer(),
          if (signedIn)
            RoundIconButton('menu', label: 'Menu', onTap: () => AppSwitcherButton.showSwitcher(context, ref)),
        ],
      ),
    );
  }
}
