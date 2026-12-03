import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/clinic.dart';
import '../../../core/models/json.dart';
import '../../../core/state.dart';

/// `/clinics/*`. Permissions are the server's (require_member): a non-member gets 404, a role that
/// may not do something gets 403. The app hides owner actions but never relies on that.
final clinicRepoProvider = Provider((ref) => ClinicRepository(ref));

class ClinicRepository {
  ClinicRepository(this._ref);
  final Ref _ref;

  Future<Clinic> create(J body) async => Clinic.fromJson(await _ref.read(apiProvider).post<J>('/clinics', body));
  Future<Clinic> update(String id, J body) async =>
      Clinic.fromJson(await _ref.read(apiProvider).patch<J>('/clinics/$id', body));

  Future<void> updateMember(String clinicId, String userId, J body) =>
      _ref.read(apiProvider).patch<J>('/clinics/$clinicId/members/$userId', body);

  Future<Invite> invite(String clinicId, String email, String role) async => Invite.fromJson(
    await _ref.read(apiProvider).post<J>('/clinics/$clinicId/invitations', {'email': email, 'role': role}),
  );
  Future<void> revoke(String clinicId, String inviteId) =>
      _ref.read(apiProvider).delete<void>('/clinics/$clinicId/invitations/$inviteId');
}

final membershipProvider = FutureProvider.autoDispose.family<Membership, String>(
  (ref, id) async => Membership.fromJson(await ref.read(apiProvider).get<J>('/clinics/$id')),
);

final membersProvider = FutureProvider.autoDispose.family<List<Member>, String>(
  (ref, id) async =>
      (await ref.read(apiProvider).get<List<dynamic>>('/clinics/$id/members')).cast<J>().map(Member.fromJson).toList(),
);

/// Owners only (the server answers 403 to anyone else).
final invitesProvider = FutureProvider.autoDispose.family<List<Invite>, String>(
  (ref, id) async =>
      (await ref.read(apiProvider).get<List<dynamic>>('/clinics/$id/invitations'))
          .cast<J>()
          .map(Invite.fromJson)
          .toList(),
);
