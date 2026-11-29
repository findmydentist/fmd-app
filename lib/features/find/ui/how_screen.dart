import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';

/// B4: copied from the prototype (p1-how) = client/main/.../dentists/how-results-work/page.tsx.
/// Keep in step with server/app/services/search/scoring.py.
class HowScreen extends StatelessWidget {
  const HowScreen({super.key});

  Widget _sec(String title, List<Widget> body) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: T.h3)),
          const Gap(8),
          ...body,
        ],
      ),
    ),
  );

  Widget _p(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(t, style: T.bodyMuted),
  );

  Widget _li(int n, String bold, String rest) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 22, child: Text('$n.', style: T.bodyMuted)),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: T.bodyMuted,
              children: [
                TextSpan(
                  text: bold,
                  style: const TextStyle(color: T.fg, fontWeight: FontWeight.w700),
                ),
                TextSpan(text: ' $rest'),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => PushedPage(
    title: 'Find a dentist',
    children: [
      const Heading(
        'How FMD orders results',
        sub: 'What decides which dentists you see when you search, and in what order.',
      ),
      _sec('No dentist can pay to rank higher', [
        _p(
          "Payment plays no part in the order of results. That includes a dentist's FMD membership. FMD doesn't "
          'show sponsored or promoted dentists in search.',
        ),
      ]),
      _sec('Who appears', [
        _p(
          'Only dentists whose registration FMD has checked with their State Dental Council. FMD also checks '
          "their BDS and any MDS against the certificates. A dentist doesn't appear while FMD has suspended "
          'their profile.',
        ),
      ]),
      _sec('What decides the order', [
        _li(
          1,
          'How well they match your search.',
          'This counts most. A dentist with a verified MDS in the specialty you need comes first. Next come '
              'dentists who list the treatment, or work in the area you described. A dentist whose name '
              "matches comes up when you search for a name. Each result says why it's shown.",
        ),
        _li(
          2,
          'How complete their profile is.',
          'This counts a little. A photo, a description and the treatments they offer give you more to go on.',
        ),
        _li(
          3,
          'New on FMD.',
          'Dentists who joined in the last 60 days get a small lift that fades away, so newcomers get a fair '
              "first look. It's never enough to put them above a clearly better match.",
        ),
        _p(
          'When dentists match equally well, their order changes from day to day, so no one holds the top '
          'spot. It stays the same within a day, so you can page back and forth.',
        ),
        _p(
          "Years of experience don't change the order unless you choose “Most experienced”. FMD counts "
          'experience only from dates it has verified.',
        ),
      ]),
      _sec('Searching in your own words', [
        _p(
          'You can describe a problem, like “bleeding gums” or “my child has a cavity”. FMD matches it to the '
          'kinds of dentists and treatments that usually help. This is only a suggestion, not a diagnosis; a '
          'dentist will examine you and advise you.',
        ),
      ]),
      _sec('What FMD checks, and what dentists write', [
        _p(
          'FMD checks the registration, degrees and specialties. The description, areas of practice, '
          'treatments, languages, awards and memberships are written by the dentist. FMD can hide anything '
          'that breaks its rules.',
        ),
      ]),
      _sec('What FMD keeps about searches', [
        _p(
          'To improve search, FMD keeps the words searched, the filters, the number of results and which '
          "result was opened. It doesn't keep who searched: no name, account, phone number or IP address. "
          "Long numbers are removed from searches before they're saved. These records are deleted after 90 "
          'days.',
        ),
      ]),
    ],
  );
}
