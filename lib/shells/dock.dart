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

/// Bottom tab bar as in the website's phone view: icon over label.
class DockScaffold extends StatelessWidget {
  const DockScaffold({super.key, required this.shell, required this.tabs});
  final StatefulNavigationShell shell;
  final List<DockTab> tabs;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBody: true,
      // No cross-fade: the shell holds a GlobalKey and can't be in the tree twice.
      body: shell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: T.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          border: Border(top: BorderSide(color: T.border)),
          boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, -6))],
        ),
        padding: EdgeInsets.only(top: 6, bottom: 6 + bottom),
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
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => shell.goBranch(t.branch, initialLocation: t.branch == shell.currentIndex),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FmdIcon(t.icon, size: 22, color: shell.currentIndex == t.branch ? T.fg : T.muted),
                          const SizedBox(height: 4),
                          Text(
                            t.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: shell.currentIndex == t.branch ? FontWeight.w700 : FontWeight.w500,
                              color: shell.currentIndex == t.branch ? T.fg : T.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
