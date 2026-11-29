import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/json.dart';
import '../../../core/state.dart';
import '../../verification/data/verification_repository.dart';

final dentistProfileRepoProvider = Provider((ref) => DentistProfileRepository(ref));

/// `/me/dentist-profile*`. Each write answers with DentistProfileRead; we then re-read /auth/me
/// so every screen (Home, Account, My profile) shows the same thing.
class DentistProfileRepository {
  DentistProfileRepository(this._ref);
  final Ref _ref;

  Future<void> _after(Future<J> write) async {
    await write;
    await _ref.read(sessionProvider.notifier).reload();
  }

  /// A patient calling this becomes a dentist. Changing council/number resets verification.
  Future<void> saveRegistration(String council, String number, int year) async {
    await _after(
      _ref.read(apiProvider).put<J>('/me/dentist-profile', {
        'council': council,
        'registration_no': number,
        'registration_year': year,
      }),
    );
    _ref.invalidate(verificationProvider);
  }

  /// Send both (it replaces both).
  Future<void> saveDetails({required String? about, required List<String> languages}) =>
      _after(_ref.read(apiProvider).patch<J>('/me/dentist-profile/details', {'about': about, 'languages': languages}));

  /// Replaces the whole section. Existing entries keep their `id`, so FMD's "hidden" decisions stay.
  Future<void> saveItems(String kind, List<J> items) =>
      _after(_ref.read(apiProvider).put<J>('/me/dentist-profile/items/$kind', {'items': items}));
}
