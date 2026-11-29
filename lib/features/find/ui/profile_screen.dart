import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/models/me.dart' show ProfileItem;
import '../../../core/models/providers.dart';
import '../../../core/rules/rules.dart' as rules;
import '../../../core/widgets/profile_header.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
import '../../booking/data/booking_repository.dart' show providerClinicProvider;
import '../../booking/ui/schedule_view.dart';
import '../data/find_repository.dart';
import 'find_screen.dart' show ChipList, RegVerified, publicPhoto;

/// B3: what patients see. Everything comes from GET /providers/{id}.
class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen(this.id, {super.key, this.searchId, this.position});
  final String id;
  final String? searchId;
  final int? position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (id: id, sid: searchId, pos: position);
    final r = ref.watch(providerDetailProvider(args));
    return PushedPage(
      title: 'Find a dentist',
      children: [
        ...r.when(
          loading: () => [
            const Skeleton(height: 200, radius: T.radius),
            const Gap(12),
            const SkeletonList(count: 3, height: 90),
          ],
          error: (e, _) => [
            ApiError.from(e).notFound
                ? const StateView(icon: 'search', title: 'Dentist not found', body: "This profile isn't listed on FMD.")
                : ErrorView(e, onRetry: () => ref.invalidate(providerDetailProvider(args))),
          ],
          data: (d) => publicProfileBody(d),
        ),
      ],
    );
  }
}

String? _years(ProfileItem i) => i.startYear == null
    ? null
    : i.endYear == i.startYear
    ? '${i.startYear}'
    : '${i.startYear} – ${i.endYear ?? 'present'}';

Widget _section(String title, String? note, List<Widget> body) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: CardBox(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(header: true, child: Text(title, style: T.h3)),
            if (note != null) Text(note, style: T.small),
          ],
        ),
        const Gap(10),
        ...body,
      ],
    ),
  ),
);

Widget _rows(String title, List<ProfileItem> items) => _section(title, 'As listed by the dentist', [
  for (final i in items)
    Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(i.label, style: T.body.copyWith(fontWeight: FontWeight.w600)),
          if (i.organisation != null || i.city != null || i.startYear != null)
            Text(
              [
                [i.organisation, i.city].whereType<String>().join(', '),
                _years(i),
              ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
              style: T.small,
            ),
        ],
      ),
    ),
]);

/// Head and Book button as on the website, then About | Clinic.
List<Widget> publicProfileBody(ProviderDetail d) {
  final degrees = {for (final x in d.degrees) x.degree}.join(', ');
  final exp = rules.experienceLine(d.experienceYears, d.specialistYears);
  return [
    ProfileHeader(
      name: rules.drName(d.name),
      image: publicPhoto(d.photoUrl),
      badges: [
        const Pill('Verified', color: T.ok, icon: 'check'),
        Pill(d.specialties.isEmpty ? 'Dentist' : d.specialties.join(', ')),
        if (degrees.isNotEmpty) Pill(degrees, color: T.muted),
      ],
      lines: [?exp],
      actions: [
        if (Config.demo)
          Expanded(
            child: Builder(
              builder: (context) =>
                  Btn('Book an appointment', icon: 'cal', onPressed: () => context.push('/book/${d.publicId}')),
            ),
          )
        else
          const Expanded(
            child: Notice(
              "Online booking is coming soon. Until then, contact the dentist's clinic directly.",
              icon: 'cal',
            ),
          ),
      ],
    ),
    const Gap(12),
    RegVerified(d.councilName),
    const Gap(6),
    SelectableText(
      'Reg. no. ${d.registrationNo ?? ''}${d.registrationYear != null ? ' · registered ${d.registrationYear}' : ''} · '
      'FMD Dentist ID ${d.publicId}',
      style: T.small,
    ),
    if (d.languages.isNotEmpty) ...[const Gap(8), Text(d.languages.join(', '), style: T.bodyMuted)],
    if (d.treatments.isNotEmpty) ...[const Gap(14), _Highlights(d.treatments)],
    const Gap(16),
    _ProfileTabs(d),
  ];
}

/// Round initials for the first treatments, like the website's highlights.
class _Highlights extends StatelessWidget {
  const _Highlights(this.items);
  final List<String> items;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final t in items.take(6))
          SizedBox(
            width: 84,
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: T.surface2,
                      border: Border.all(color: T.accent, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(t[0].toUpperCase(), style: T.cardTitle),
                  ),
                ),
                const Gap(6),
                Text(t, style: T.small, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
      ],
    ),
  );
}

class _ProfileTabs extends ConsumerStatefulWidget {
  const _ProfileTabs(this.d);
  final ProviderDetail d;
  @override
  ConsumerState<_ProfileTabs> createState() => _ProfileTabsState();
}

class _ProfileTabsState extends ConsumerState<_ProfileTabs> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (Config.demo) ...[
          Segmented(tabs: const ['About', 'Clinic'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
          const Gap(14),
        ],
        if (_tab == 1) _ClinicTab(d.publicId) else ..._about(d),
        Text(
          'FMD checks registrations and degrees. Everything marked “as listed by the dentist” is their own '
          "description. FMD doesn't give medical advice.",
          style: T.small,
        ),
      ],
    );
  }

  List<Widget> _about(ProviderDetail d) => [
    if (d.about != null) _section('About', 'Written by the dentist', [Text(d.about!, style: T.body)]),
    if (d.degrees.isNotEmpty)
      _section('Education', 'Checked by FMD against the certificates', [
        for (final x in d.degrees)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text.rich(
              TextSpan(
                style: T.bodyMuted,
                children: [
                  TextSpan(
                    text: rules.degreeTitle(x.degree, x.specialtyName),
                    style: const TextStyle(color: T.fg, fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' · ${x.institute}, ${x.year}'),
                ],
              ),
            ),
          ),
      ]),
    if (d.practiceAreas.isNotEmpty)
      _section('Areas of practice', 'As listed by the dentist', [ChipList(d.practiceAreas)]),
    if (d.treatments.isNotEmpty) _section('Treatments offered', 'As listed by the dentist', [ChipList(d.treatments)]),
    if (d.experience.isNotEmpty) _rows('Experience', d.experience),
    if (d.languages.isNotEmpty) _section('Languages', null, [Text(d.languages.join(', '), style: T.body)]),
    if (d.awards.isNotEmpty) _rows('Awards and recognitions', d.awards),
    if (d.memberships.isNotEmpty) _rows('Memberships', d.memberships),
  ];
}

class _ClinicTab extends ConsumerWidget {
  const _ClinicTab(this.publicId);
  final String publicId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(providerClinicProvider(publicId))
      .when(
        loading: () => const Skeleton(height: 160, radius: T.radius),
        error: (e, _) => ErrorView(e, onRetry: () => ref.invalidate(providerClinicProvider(publicId))),
        data: (c) => c == null
            ? const StateView(icon: 'pin', title: 'No clinic listed yet')
            : _section(c.name ?? 'Clinic', null, [ScheduleView(c)]),
      );
}
