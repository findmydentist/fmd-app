import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../core/widgets/ui.dart';

class DockTab {
  const DockTab(this.icon, this.label, this.branch);
  final String icon, label;

  /// Index of the StatefulShellRoute branch this tab opens.
  final int branch;
}

/// Floating dock (docs/05-design.md): inset 14, 20 above the bottom, radius 26, icons only with
/// labels for screen readers, a soft pill behind the active tab.
class DockScaffold extends StatelessWidget {
  const DockScaffold({super.key, required this.shell, required this.tabs});
  final StatefulNavigationShell shell;
  final List<DockTab> tabs;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 160),
        child: KeyedSubtree(key: ValueKey(shell.currentIndex), child: shell),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(14, 0, 14, 20 + (bottom > 0 ? bottom - 8 : 0)),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: T.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: T.border),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Row(
            children: [
              for (final t in tabs)
                Expanded(
                  child: Semantics(
                    label: t.label,
                    selected: shell.currentIndex == t.branch,
                    button: true,
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => shell.goBranch(t.branch, initialLocation: t.branch == shell.currentIndex),
                      child: Center(
                        child: AnimatedContainer(
                          duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
                          width: 52,
                          height: 40,
                          decoration: BoxDecoration(
                            color: shell.currentIndex == t.branch ? T.soft : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: FmdIcon(t.icon, size: 22, color: shell.currentIndex == t.branch ? T.accent : T.muted),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
