// Phase 3: Clinic OS day, calendar, patients and tasks. The backend has NO such API yet; these are the
// proposed endpoints (docs/apis-phase3.md), answered only by the demo backend and shown only in demo builds.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/json.dart';
import '../../../core/state.dart';

const visitStatus = {
  'unconfirmed': 'Unconfirmed',
  'confirmed': 'Confirmed',
  'checked_in': 'Checked in',
  'completed': 'Completed',
  'no_show': 'No-show',
  'cancelled': 'Cancelled',
};

class Visit {
  Visit.fromJson(J j)
    : id = j['id'] as String,
      date = j['date'] as String,
      time = j['time'] as String,
      patientId = j['patient_id'] as String?,
      patientName = j['patient_name'] as String? ?? 'Patient',
      type = j['type'] as String? ?? '',
      dentist = j['dentist'] as String? ?? '',
      status = j['status'] as String,
      viaFmd = j['via_fmd'] as bool? ?? false;
  final String id, date, time, patientName, type, dentist, status;
  final String? patientId;
  final bool viaFmd;
}

typedef ClinicDay = ({bool closed, List<Visit> visits, List<({String date, int booked})> week});
typedef ClinicDate = ({String clinic, String? date});

/// GET /clinics/{id}/today: counted by the server.
final todayProvider = FutureProvider.autoDispose.family<J, String>(
  (ref, id) => ref.read(apiProvider).get<J>('/clinics/$id/today'),
);

final clinicDayProvider = FutureProvider.autoDispose.family<ClinicDay, ClinicDate>((ref, a) async {
  final r = await ref.read(apiProvider).get<J>('/clinics/${a.clinic}/appointments', query: {'date': a.date});
  return (
    closed: r['closed'] as bool,
    visits: objs(r['appointments']).map(Visit.fromJson).toList(),
    week: [for (final d in objs(r['week'])) (date: d['date'] as String, booked: d['booked'] as int)],
  );
});

typedef PatientQuery = ({String clinic, String q, String flag});

final patientsProvider = FutureProvider.autoDispose.family<List<J>, PatientQuery>(
  (ref, a) async => objs(
    await ref.read(apiProvider).get<List<dynamic>>('/clinics/${a.clinic}/patients', query: {'q': a.q, 'flag': a.flag}),
  ),
);

final patientProvider = FutureProvider.autoDispose.family<J, ({String clinic, String id})>(
  (ref, a) => ref.read(apiProvider).get<J>('/clinics/${a.clinic}/patients/${a.id}'),
);

final tasksProvider = FutureProvider.autoDispose.family<List<J>, String>(
  (ref, id) async => objs(await ref.read(apiProvider).get<List<dynamic>>('/clinics/$id/tasks')),
);

final opsRepoProvider = Provider((ref) => OpsRepository(ref));

class OpsRepository {
  OpsRepository(this._ref);
  final Ref _ref;

  void _refreshDay() => _ref
    ..invalidate(clinicDayProvider)
    ..invalidate(todayProvider);

  Future<void> setStatus(String clinic, Visit v, String status) async {
    try {
      await _ref.read(apiProvider).patch<J>('/clinics/$clinic/appointments/${v.id}?date=${v.date}', {'status': status});
    } finally {
      _refreshDay();
    }
  }

  Future<void> book(String clinic, J body) async {
    await _ref.read(apiProvider).post<J>('/clinics/$clinic/appointments', body);
    _refreshDay();
  }

  Future<void> addPatient(String clinic, J body) async {
    await _ref.read(apiProvider).post<J>('/clinics/$clinic/patients', body);
    _ref.invalidate(patientsProvider);
  }

  Future<void> addNote(String clinic, String patient, String text) async {
    await _ref.read(apiProvider).post<J>('/clinics/$clinic/patients/$patient/notes', {'text': text});
    _ref.invalidate(patientProvider((clinic: clinic, id: patient)));
  }

  Future<void> addTask(String clinic, String title) async {
    await _ref.read(apiProvider).post<List<dynamic>>('/clinics/$clinic/tasks', {'title': title});
    _ref.invalidate(tasksProvider(clinic));
    _ref.invalidate(todayProvider);
  }

  Future<void> setTask(String clinic, String id, bool done) async {
    await _ref.read(apiProvider).patch<List<dynamic>>('/clinics/$clinic/tasks/$id', {'done': done});
    _ref.invalidate(tasksProvider(clinic));
    _ref.invalidate(todayProvider);
  }
}
