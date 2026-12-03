import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/scaffolds.dart';
import 'registration_form.dart';

/// B9 "Are you a dentist?": a patient adds a registration, becomes a dentist and goes to verification.
class BecomeDentistScreen extends StatelessWidget {
  const BecomeDentistScreen({super.key});
  @override
  Widget build(BuildContext context) => PushedPage(
    title: '',
    children: [
      const Heading(
        'Add your council registration',
        sub:
            'Your State Dental Council and registration number. Our verification team confirms them with the '
            'council before patients see a “Registration verified” badge.',
      ),
      RegistrationForm(dp: null, onSaved: () => context.go('/verify')),
    ],
  );
}
