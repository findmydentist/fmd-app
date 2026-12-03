// Phase 4: health records, time-limited sharing and access history. The backend has NO such API yet; these are
// the proposed endpoints (docs/apis-phase4.md), answered only by the demo backend and shown in demo builds only.
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_error.dart';
import '../../../core/models/json.dart';
import '../../../core/state.dart';

const recordTypes = {
  'xray': 'X-ray',
  'report': 'Report',
  'plan': 'Treatment plan',
  'prescription': 'Prescription',
  'photo': 'Photo',
  'invoice': 'Invoice',
  'other': 'Other',
};

class HealthRecord {
  HealthRecord.fromJson(J j)
    : id = j['id'] as String,
      title = j['title'] as String,
      type = j['type'] as String,
      date = j['date'] as String,
      clinic = j['clinic'] as String?,
      dentist = j['dentist'] as String?,
      note = j['note'] as String?,
      source = j['source'] as String,
      mime = j['mime'] as String,
      size = j['size'] as int? ?? 0,
      shared = j['shared'] as bool? ?? false,
      access = objs(j['access']);
  final String id, title, type, date, source, mime;
  final String? clinic, dentist, note;
  final int size;
  final bool shared;
  final List<J> access; // on the detail only
  bool get isImage => mime.startsWith('image/');
  String get from => source == 'you' ? 'Added by you' : [clinic, dentist].whereType<String>().join(' · ');
}

class RecordShare {
  RecordShare.fromJson(J j)
    : id = j['id'] as String,
      recipient = j['recipient_name'] as String,
      kind = j['recipient_kind'] as String,
      recordIds = strs(j['record_ids']),
      note = j['note'] as String?,
      expiresAt = DateTime.parse(j['expires_at'] as String),
      state = j['state'] as String;
  final String id, recipient, kind, state;
  final List<String> recordIds;
  final String? note;
  final DateTime expiresAt;
  bool get active => state == 'active';
}

final recordsProvider = FutureProvider.autoDispose<List<HealthRecord>>((ref) async {
  ref.watch(sessionProvider.select((s) => s.value?.id));
  return (await ref.read(apiProvider).get<List<dynamic>>('/me/records')).cast<J>().map(HealthRecord.fromJson).toList();
});

final recordProvider = FutureProvider.autoDispose.family<HealthRecord, String>(
  (ref, id) async => HealthRecord.fromJson(await ref.read(apiProvider).get<J>('/me/records/$id')),
);

final sharesProvider = FutureProvider.autoDispose<List<RecordShare>>((ref) async {
  ref.watch(sessionProvider.select((s) => s.value?.id));
  return (await ref.read(apiProvider).get<List<dynamic>>('/me/shares')).cast<J>().map(RecordShare.fromJson).toList();
});

/// A record's file bytes, by API path (own record, or one shared with a clinic).
final recordFileProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, path) async {
  try {
    final r = await ref.read(apiProvider).dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes));
    ref.keepAlive(); // thumbnails shouldn't reload on every scroll
    return Uint8List.fromList(r.data!);
  } on DioException catch (e) {
    throw ApiError.from(e);
  }
});

final sharedWithClinicProvider = FutureProvider.autoDispose.family<List<J>, String>(
  (ref, clinic) async => objs(await ref.read(apiProvider).get<List<dynamic>>('/clinics/$clinic/shared')),
);

final recipientsProvider = FutureProvider.autoDispose.family<List<J>, String>(
  (ref, q) async => objs(await ref.read(apiProvider).get<List<dynamic>>('/me/records/recipients', query: {'q': q})),
);

final recordsRepoProvider = Provider((ref) => RecordsRepository(ref));

class RecordsRepository {
  RecordsRepository(this._ref);
  final Ref _ref;

  void _refresh() => _ref
    ..invalidate(recordsProvider)
    ..invalidate(recordProvider)
    ..invalidate(sharesProvider);

  Future<void> upload({
    required String path,
    required String filename,
    required String title,
    required String type,
  }) async {
    await _ref
        .read(apiProvider)
        .post<J>(
          '/me/records',
          FormData.fromMap({
            'title': title,
            'type': type,
            'file': MultipartFile.fromFileSync(path, filename: filename),
          }),
        );
    _refresh();
  }

  Future<void> delete(String id) async {
    await _ref.read(apiProvider).delete<void>('/me/records/$id');
    _refresh();
  }

  Future<void> share({required J recipient, required List<String> records, required int days, String? note}) async {
    await _ref.read(apiProvider).post<J>('/me/shares', {
      'recipient_kind': recipient['kind'],
      'recipient_id': recipient['id'],
      'recipient_name': (recipient['name'] as String).replaceFirst('Dr. ', ''),
      'record_ids': records,
      'days': days,
      'note': note,
    });
    _refresh();
  }

  Future<void> stopSharing(String shareId) async {
    await _ref.read(apiProvider).delete<void>('/me/shares/$shareId');
    _refresh();
  }
}
