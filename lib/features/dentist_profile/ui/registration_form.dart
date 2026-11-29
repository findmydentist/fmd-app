import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/models/me.dart';
import '../../../core/reference.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/ui/auth_screens.dart' show fillOut;
import '../data/dentist_profile_repository.dart';

/// B8: State Dental Council, registration number and year. Used in My profile, verification
/// step 1 and B9.
class RegistrationForm extends ConsumerStatefulWidget {
  const RegistrationForm({super.key, required this.dp, required this.onSaved});
  final DentistProfile? dp;
  final VoidCallback onSaved;
  @override
  ConsumerState<RegistrationForm> createState() => _RegistrationFormState();
}

class _RegistrationFormState extends ConsumerState<RegistrationForm> {
  late String? _council = widget.dp?.council;
  late final _no = TextEditingController(text: widget.dp?.registrationNo ?? '');
  late final _year = TextEditingController(text: widget.dp?.registrationYear?.toString() ?? '');
  String? _error;

  bool get _had => widget.dp?.council != null;

  @override
  void dispose() {
    _no.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_council == null) return setState(() => _error = 'Please select an item in the list: State Dental Council.');
    if (_no.text.trim().isEmpty) return setState(() => _error = fillOut('Registration number'));
    if (_year.text.trim().isEmpty) return setState(() => _error = fillOut('Year of registration'));
    final year = int.parse(_year.text.trim());
    if (year < 1900) return setState(() => _error = 'Value must be greater than or equal to 1900.');
    if (year > DateTime.now().year) return setState(() => _error = "Registration year can't be in the future");
    setState(() => _error = null);
    try {
      await ref.read(dentistProfileRepoProvider).saveRegistration(_council!, _no.text.trim(), year);
      widget.onSaved();
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final councils = ref.watch(councilsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        councils.when(
          loading: () => const Padding(padding: EdgeInsets.only(bottom: 14), child: Skeleton(height: 50)),
          error: (e, _) => ErrorView(e, onRetry: () => ref.invalidate(councilsProvider)),
          data: (c) => SelectField<String>(
            label: 'State Dental Council',
            items: c,
            value: _council,
            hint: "Choose the council you're registered with",
            onChanged: (v) => setState(() => _council = v),
          ),
        ),
        Field(
          label: 'Registration number',
          controller: _no,
          maxLength: 50,
          hint: 'e.g. A-12345',
          capitalization: TextCapitalization.characters,
        ),
        Field(
          label: 'Year of registration',
          controller: _year,
          keyboard: TextInputType.number,
          hint: 'e.g. ${DateTime.now().year - 5}',
          formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: T.surface2, borderRadius: BorderRadius.circular(T.radiusSm)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Type the number exactly as it is printed on your council registration certificate, with any letters, '
                'dashes or slashes. Formats differ between councils, for example:',
                style: T.small,
              ),
              const Gap(8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final x in const ['A-12345', '12345', 'MP/4567/2015', 'KDC 9876'])
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        x,
                        style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: T.fg),
                      ),
                    ),
                ],
              ),
              const Gap(8),
              Text('The year is the year on that certificate, when you were first registered.', style: T.small),
            ],
          ),
        ),
        if (_had)
          const Notice(
            'Changing your council or registration number resets verification.',
            color: T.warning,
            icon: 'alert',
          ),
        ErrorBox(_error),
        Btn.small(
          _had ? 'Save registration' : 'Save and continue',
          kind: BtnKind.primary,
          busyLabel: 'Saving…',
          onPressed: _save,
        ),
      ],
    );
  }
}
