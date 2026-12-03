import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import 'ui.dart';

/// The website's profile head: a cover, a large round avatar over its edge, name, badges, a line
/// and the page's actions.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.name,
    this.avatar,
    this.image,
    this.badges = const [],
    this.lines = const [],
    this.actions = const [],
  });
  final String name;

  /// A ready avatar widget (own photo), or [image] / initials.
  final Widget? avatar;
  final ImageProvider? image;
  final List<Widget> badges, actions;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 168,
        child: Stack(
          children: [
            Container(
              height: 108,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(T.radius),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF10304A), Color(0xFF0B1730), T.surface],
                ),
              ),
            ),
            Positioned(
              left: 12,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: T.bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: T.accent, width: 2),
                ),
                child: avatar ?? Avatar(name: name, image: image, size: 108),
              ),
            ),
          ],
        ),
      ),
      const Gap(12),
      Semantics(header: true, child: Text(name, style: T.title)),
      if (badges.isNotEmpty) ...[const Gap(8), Wrap(spacing: 8, runSpacing: 6, children: badges)],
      for (final l in lines)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(l, style: T.bodyMuted),
        ),
      if (actions.isNotEmpty) ...[const Gap(14), Row(children: actions)],
    ],
  );
}
