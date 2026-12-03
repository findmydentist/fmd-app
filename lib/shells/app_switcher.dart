import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../core/models/clinic.dart';
import '../core/state.dart';
import '../core/widgets/ui.dart';

/// Role switching: FMD Main (patient or dentist view, from /auth/me) and each clinic workspace.
class AppSwitcherButton extends ConsumerWidget {
  const AppSwitcherButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider).value;
    if (me == null) return const SizedBox.shrink();
    final clinicId = ref.watch(activeClinicProvider);
    final current = clinicId == null
        ? 'FMD Main'
        : me.workspaces.where((w) => w.clinicId == clinicId).firstOrNull?.clinicName ?? 'Clinic OS';
    return Semantics(
      button: true,
      label: 'Switch app or workspace. Now: $current',
      excludeSemantics: true,
      child: Material(
        color: T.surface,
        shape: const StadiumBorder(side: BorderSide(color: T.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => showSwitcher(context, ref),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, maxWidth: 220),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FmdIcon('swap', size: 16, color: T.muted),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(current, overflow: TextOverflow.ellipsis, style: T.label),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> showSwitcher(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    showDragHandle: true,
    builder: (sheet) {
      final me = ref.read(sessionProvider).value!;
      final active = ref.read(activeClinicProvider);
      void go(String path, [String? clinic]) {
        Navigator.pop(sheet);
        ref.read(activeClinicProvider.notifier).open(clinic);
        context.go(path);
      }

      Widget row(String title, String sub, bool selected, VoidCallback onTap) => ListTile(
        minTileHeight: 56,
        onTap: onTap,
        selected: selected,
        title: Text(title, style: T.h3),
        subtitle: Text(sub, style: T.small),
        trailing: selected ? const FmdIcon('check', size: 18, color: T.accent) : null,
      );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('Switch to', style: T.cardTitle),
              ),
              row('FMD Main', me.isDentist ? 'Dentist' : 'Patient', active == null, () => go('/home')),
              for (final w in me.workspaces)
                row(
                  w.clinicName,
                  'Clinic OS · ${roleLabels[w.role]}',
                  active == w.clinicId,
                  () => go('/clinic/home', w.clinicId),
                ),
              ListTile(
                minTileHeight: 52,
                leading: const FmdIcon('plus', size: 20, color: T.accent),
                title: Text('Register a clinic', style: T.h3.copyWith(color: T.accent)),
                onTap: () {
                  Navigator.pop(sheet);
                  context.push('/clinic/register');
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
