// Phase 2: booking. The backend has NO booking API yet (docs/07-roadmap.md). These are the proposed
// endpoints (docs/apis-phase2.md), answered only by the demo backend; screens that use them are shown
// in demo builds only.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/json.dart';
import '../../../core/state.dart';

/// Visit types as on the website (fmd-website/web/src/sample/bookings.ts).
const visitTypes = {
  'consultation': ('Consultation', 'First visit or a new problem, about 30 min'),
  'cleaning': ('Teeth cleaning', 'Scaling and polishing, about 45 min'),
  'followup': ('Follow-up visit', 'Check-up after earlier treatment, about 20 min'),
  'treatment': ('Treatment visit', 'Treatment your dentist already advised, about 60 min'),
};

class DaySlots {
  DaySlots.fromJson(J j) : date = j['date'] as String, slots = strs(j['slots']);
  final String date; // yyyy-mm-dd, India
  final List<String> slots; // HH:mm, India
}

class Appointment {
  Appointment.fromJson(J j)
    : id = j['id'] as String,
      publicId = j['public_id'] as String,
      dentistName = j['dentist_name'] as String,
      date = j['date'] as String,
      time = j['time'] as String,
      reason = j['reason'] as String,
      note = j['note'] as String?,
      status = j['status'] as String;
  final String id, publicId, dentistName, date, time, reason, status;
  final String? note;

  /// The instant, from India's fixed +05:30.
  DateTime get startsAt => DateTime.parse('${date}T$time:00+05:30');
  bool get upcoming => (status == 'requested' || status == 'confirmed') && startsAt.isAfter(DateTime.now());
  String get statusLabel => switch (status) {
    'requested' => 'Requested',
    'confirmed' => 'Confirmed',
    _ => 'Cancelled',
  };
}

String fmtDay(String date) => DateFormat('EEE, d MMM').format(DateTime.parse(date));
String fmtTime(String hhmm) => DateFormat('h:mm a').format(DateTime.parse('2000-01-01T$hhmm:00'));

final slotsProvider = FutureProvider.autoDispose.family<List<DaySlots>, String>(
  (ref, publicId) async =>
      objs((await ref.read(apiProvider).get<J>('/providers/$publicId/slots'))['days']).map(DaySlots.fromJson).toList(),
);

final appointmentsProvider = FutureProvider.autoDispose<List<Appointment>>((ref) async {
  ref.watch(sessionProvider.select((s) => s.value?.id));
  final list = await ref.read(apiProvider).get<List<dynamic>>('/me/appointments');
  return list.cast<J>().map(Appointment.fromJson).toList();
});

final bookingRepoProvider = Provider((ref) => BookingRepository(ref));

class BookingRepository {
  BookingRepository(this._ref);
  final Ref _ref;

  Future<Appointment> book({
    required String publicId,
    required String date,
    required String time,
    required String reason,
    String? note,
  }) async {
    final r = await _ref.read(apiProvider).post<J>('/me/appointments', {
      'public_id': publicId,
      'date': date,
      'time': time,
      'reason': reason,
      'note': note,
    });
    _ref.invalidate(appointmentsProvider);
    return Appointment.fromJson(r);
  }

  Future<void> cancel(String id) async {
    await _ref.read(apiProvider).post<J>('/me/appointments/$id/cancel');
    _ref.invalidate(appointmentsProvider);
  }
}
