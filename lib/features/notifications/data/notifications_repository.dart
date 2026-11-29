// Phase 5: in-app notifications. The backend has NO such API (and no push): these are the proposed endpoints
// (docs/apis-phase5.md), answered only by the demo backend and shown in demo builds only.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/json.dart';
import '../../../core/state.dart';

class AppNotification {
  AppNotification.fromJson(J j)
    : id = j['id'] as String,
      kind = j['kind'] as String,
      title = j['title'] as String,
      body = j['body'] as String,
      link = j['link'] as String?,
      at = DateTime.parse(j['at'] as String),
      read = j['read'] as bool? ?? false;
  final String id, kind, title, body;
  final String? link;
  final DateTime at;
  final bool read;
}

const notificationCategories = {
  'appointments': ('Appointments', 'Requests, confirmations and changes'),
  'records': ('Health records', 'When records are shared or opened'),
  'verification': ('Verification', 'Updates on your dentist verification'),
  'clinic': ('Clinic team', 'Invites and staff changes'),
};

/// Newest first. Checked again every 20 seconds while something shows it.
final notificationsProvider = FutureProvider.autoDispose<List<AppNotification>>((ref) async {
  final signedIn = ref.watch(sessionProvider.select((s) => s.value?.id));
  if (signedIn == null) return const [];
  // ponytail: polling, because there is no push yet; replace with FCM/APNs messages.
  final timer = Timer(const Duration(seconds: 20), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return (await ref.read(apiProvider).get<List<dynamic>>('/me/notifications'))
      .cast<J>()
      .map(AppNotification.fromJson)
      .toList();
});

final notificationPrefsProvider = FutureProvider.autoDispose<J>(
  (ref) => ref.read(apiProvider).get<J>('/me/notifications/preferences'),
);

final notificationsRepoProvider = Provider((ref) => NotificationsRepository(ref));

class NotificationsRepository {
  NotificationsRepository(this._ref);
  final Ref _ref;

  /// One, or all when [id] is null.
  Future<void> markRead([String? id]) async {
    await _ref.read(apiProvider).post<void>('/me/notifications/read', {'id': ?id});
    _ref.invalidate(notificationsProvider);
  }

  Future<void> setPreference(String category, bool on) async {
    await _ref.read(apiProvider).put<J>('/me/notifications/preferences', {category: on});
    _ref.invalidate(notificationPrefsProvider);
  }
}
