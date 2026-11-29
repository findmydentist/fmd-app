import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/models/me.dart' show ProfileItem;
import '../../../core/models/providers.dart';
import '../../../core/rules/rules.dart' as rules;
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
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

/// Also used for the dentist's own preview.
List<Widget> publicProfileBody(ProviderDetail d) {
  final exp = rules.experienceLine(d.experienceYears, d.specialistYears);
  final degrees = {for (final x in d.degrees) x.degree}.join(', ');
  return [
    CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(name: d.name, image: publicPhoto(d.photoUrl), size: 84),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(header: true, child: Text(rules.drName(d.name), style: T.cardTitle)),
                    const Gap(4),
                    Text(
                      '${d.specialties.isEmpty ? 'Dentist' : d.specialties.join(', ')}${degrees.isEmpty ? '' : ' · $degrees'}',
                      style: T.bodyMuted,
                    ),
                    if (exp != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(exp, style: T.small),
                      ),
                  ],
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
          const Gap(12),
          if (Config.demo)
            Builder(
              builder: (context) =>
                  Btn('Book an appointment', icon: 'cal', onPressed: () => context.push('/book/${d.publicId}')),
            )
          else
            const Notice(
              "Online booking is coming soon. Until then, contact the dentist's clinic directly.",
              icon: 'cal',
            ),
        ],
      ),
    ),
    const Gap(12),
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
    Text(
      'FMD checks registrations and degrees. Everything marked “as listed by the dentist” is their own description. '
      "FMD doesn't give medical advice.",
      style: T.small,
    ),
  ];
}
