import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/json.dart';
import '../../../core/state.dart';

final authRepoProvider = Provider((ref) => AuthRepository(ref.watch(apiProvider)));

/// `/auth/*`. Every call that starts a session sets the cookies; callers then reload /auth/me.
class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;

  /// purpose: signup | login | reset_password. 204.
  Future<void> sendOtp(String identifier, String purpose) =>
      _api.post<void>('/auth/otp', {'identifier': identifier, 'purpose': purpose});

  Future<void> register({
    required String fullName,
    required String phone,
    required String password,
    required String otp,
    required bool marketing,
    required bool dentist,
  }) =>
      _api.post<void>('/auth/register', {
        'full_name': fullName,
        'phone': phone,
        'password': password,
        'otp': otp,
        'marketing_opt_in': marketing,
        'accept_terms': true,
        'age_confirmed': true,
        'account_type': dentist ? 'dentist' : 'patient',
      });

  /// Returns a challenge token when two-step is on, else null (signed in).
  Future<String?> loginWithPassword(String login, String password) async {
    final r = await _api.post<J>('/auth/login/password', {'login': login, 'password': password});
    return r['mfa_required'] == true ? r['challenge_token'] as String : null;
  }

  Future<void> verifyMfa(String challengeToken, String code) =>
      _api.post<void>('/auth/mfa/verify', {'challenge_token': challengeToken, 'code': code});

  Future<void> loginWithOtp(String identifier, String code) =>
      _api.post<void>('/auth/login/otp', {'identifier': identifier, 'code': code});

  Future<String> verifyResetCode(String identifier, String code) async =>
      (await _api.post<J>('/auth/otp/verify', {
        'identifier': identifier,
        'purpose': 'reset_password',
        'code': code,
      }))['proof_token'] as String;

  Future<void> resetPassword(String identifier, String proof, String newPassword) => _api.post<void>(
      '/auth/password/reset', {'identifier': identifier, 'proof_token': proof, 'new_password': newPassword});
}
