part of 'demo_backend.dart';

// Phase 3 (no backend yet, docs/apis-phase3.md): a clinic's day, calendar, patients and tasks.
// Roles are enforced here: every member runs the desk; only owners and dentists read or write clinical notes.

/// Allowed status changes for a visit.
const _nextStatus = {
  'unconfirmed': ['confirmed', 'cancelled'],
  'confirmed': ['checked_in', 'no_show', 'cancelled'],
  'checked_in': ['completed'],
};

extension DemoClinicOps on DemoBackend {
  /// The demo clinic where this directory id's account works as owner or dentist.
  J? _clinicOfDentist(String publicId) {
    final a = _accounts.where((a) => (a['dentist_profile'] as J?)?['public_id'] == publicId).firstOrNull;
    if (a == null) return null;
    return _clinics
        .where((c) => objs(c['members']).any((m) => m['user_id'] == a['id'] && m['role'] != 'receptionist'))
        .firstOrNull;
  }

  /// Per-clinic records, seeded from data/clinic.json for the demo clinic.
  J _ops(J clinic) {
    final all = (_s['ops'] ??= <String, dynamic>{}) as J;
    return all.putIfAbsent(clinic['id'] as String, () {
      final seed = data.clinicSeed;
      final seeded = clinic['id'] == seed['clinic_id'];
      J copy(Object? v) => jsonDecode(jsonEncode(v)) as J;
      return <String, dynamic>{
        'patients': <dynamic>[
          if (seeded)
            for (final p in objs(seed['patients'])) copy(p),
        ],
        'plan': <dynamic>[
          if (seeded)
            for (final p in objs(seed['plan'])) copy(p),
        ],
        'tasks': <dynamic>[
          if (seeded)
            for (final t in objs(seed['tasks'])) copy(t),
        ],
        'added': <dynamic>[],
        'status': <String, dynamic>{},
      };
    }) as J;
  }

  DateTime get _istNow => DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  String get _istToday => _istNow.toIso8601String().substring(0, 10);

  bool _closedOn(J clinic, String date) =>
      (_schedule(clinic)['hours'] as Map)['${DateTime.parse(date).weekday}'] == null;

  String _accountName(String id) =>
      _accounts.where((a) => a['id'] == id).firstOrNull?['full_name'] as String? ?? 'Dentist';

  /// A day's visits: the clinic's usual plan, ones added at the desk, and requests made on FMD.
  List<J> _day(J clinic, String date) {
    final ops = _ops(clinic);
    final patients = {for (final p in objs(ops['patients'])) p['id']: p};
    final overrides = ops['status'] as J;
    final now = _istNow.toIso8601String().substring(11, 16);
    final out = <J>[];
    if (!_closedOn(clinic, date)) {
      for (final (i, s) in objs(ops['plan']).indexed) {
        final id = '$date-plan$i';
        final past = date.compareTo(_istToday) < 0 || (date == _istToday && (s['time'] as String).compareTo(now) < 0);
        out.add({
          'id': id,
          'date': date,
          'time': s['time'],
          'patient_id': s['patient_id'],
          'patient_name': patients[s['patient_id']]?['name'],
          'type': s['type'],
          'dentist': _accountName(s['dentist_id'] as String),
          'status': overrides[id] ?? (past ? 'completed' : (i % 4 == 2 ? 'unconfirmed' : 'confirmed')),
          'via_fmd': false,
        });
      }
    }
    for (final a in objs(ops['added'])) {
      if (a['date'] == date) out.add({...a, 'status': overrides[a['id']] ?? a['status'], 'via_fmd': false});
    }
    for (final a in _appointments) {
      if (a['date'] != date || _clinicOfDentist(a['public_id'] as String)?['id'] != clinic['id']) continue;
      final patient = _accounts.where((u) => u['id'] == a['user_id']).firstOrNull;
      out.add({
        'id': a['id'],
        'date': date,
        'time': a['time'],
        'patient_id': null,
        'patient_name': patient?['full_name'] ?? 'FMD patient',
        'type': const {
          'consultation': 'Consultation',
          'cleaning': 'Teeth cleaning',
          'followup': 'Follow-up visit',
          'treatment': 'Treatment visit',
        }[a['reason']],
        'dentist': a['dentist_name'],
        'status': a['status'] == 'requested' ? 'unconfirmed' : a['status'],
        'via_fmd': true,
      });
    }
    out.sort((a, b) => (a['time'] as String).compareTo(b['time'] as String));
    return out;
  }

  J _patientSummary(J p) {
    final born = DateTime.parse(p['dob'] as String);
    final now = _istNow;
    var age = now.year - born.year;
    if (now.month < born.month || (now.month == born.month && now.day < born.day)) age--;
    return {
      for (final k in ['id', 'pid', 'name', 'sex', 'phone', 'flags', 'treatment']) k: p[k],
      'age': age,
    };
  }

  _Res _opsRoutes(String m, J clinic, List<String> seg, J b, Map<String, String> q, J me) {
    final role = _member(clinic, me)['role'] as String;
    final clinical = role != 'receptionist';
    final ops = _ops(clinic);
    String date() {
      final d = q['date'] ?? _istToday;
      if (DateTime.tryParse(d) == null) _invalid('Enter a valid date');
      return d;
    }

    switch (seg[0]) {
      case 'today':
        final list = _day(clinic, _istToday);
        int count(String s) => list.where((a) => a['status'] == s).length;
        final now = _istNow.toIso8601String().substring(11, 16);
        final tasks = objs(ops['tasks']).where((t) => t['done'] != true).toList();
        return _Res(200, {
          'date': _istToday,
          'closed': _closedOn(clinic, _istToday),
          'total': list.where((a) => a['status'] != 'cancelled').length,
          'checked_in': count('checked_in'),
          'completed': count('completed'),
          'no_show': count('no_show'),
          'unconfirmed': count('unconfirmed'),
          'open_tasks': tasks.length,
          'overdue_tasks': tasks.where((t) => t['due'] == 'overdue').length,
          'next': list
              .where(
                (a) =>
                    (a['time'] as String).compareTo(now) >= 0 &&
                    const ['unconfirmed', 'confirmed'].contains(a['status']),
              )
              .take(4)
              .toList(),
        });
      case 'appointments':
        if (m == 'GET') {
          final d = date();
          final start = _istNow;
          return _Res(200, {
            'date': d,
            'closed': _closedOn(clinic, d),
            'appointments': _day(clinic, d),
            'week': [
              for (var i = 0; i < 7; i++)
                if (start.add(Duration(days: i)).toIso8601String().substring(0, 10) case final day)
                  {'date': day, 'booked': _day(clinic, day).where((a) => a['status'] != 'cancelled').length},
            ],
          });
        }
        if (m == 'POST') {
          final patient = objs(ops['patients']).where((p) => p['id'] == b['patient_id']).firstOrNull;
          if (patient == null) _invalid('Choose a patient');
          final d = '${b['date']}', time = '${b['time']}';
          if (DateTime.tryParse('${d}T$time') == null) _invalid('Choose a date and time');
          if (d.compareTo(_istToday) < 0) _invalid("That day has passed");
          if (_closedOn(clinic, d)) _conflict('The clinic is closed that day.');
          if ('${b['type'] ?? ''}'.trim().isEmpty) _invalid('Add what the visit is for');
          final dentist = _accountName('${b['dentist_id']}');
          if (_day(clinic, d).any((a) => a['time'] == time && a['dentist'] == dentist && a['status'] != 'cancelled')) {
            _conflict('$dentist already has a visit at that time.');
          }
          (ops['added'] as List).add(<String, dynamic>{
            'id': _id('visit'),
            'date': d,
            'time': time,
            'patient_id': patient['id'],
            'patient_name': patient['name'],
            'type': '${b['type']}'.trim(),
            'dentist': dentist,
            'status': 'confirmed',
          });
          return _Res(201, {'ok': true});
        }
        if (m == 'PATCH' && seg.length == 2) {
          final id = seg[1];
          final d = date();
          final a = _day(clinic, d).where((a) => a['id'] == id).firstOrNull;
          if (a == null) _notFound('Appointment not found');
          final status = '${b['status']}';
          if (!(_nextStatus[a['status']]?.contains(status) ?? false)) _conflict("That change isn't possible any more.");
          final fmd = _appointments.where((x) => x['id'] == id).firstOrNull;
          // An FMD booking is the patient's own record too: they see the new status.
          fmd != null ? fmd['status'] = status : (ops['status'] as J)[id] = status;
          if (fmd != null) {
            final text = const {
              'confirmed': 'Your appointment is confirmed',
              'cancelled': 'The clinic cancelled your appointment',
              'checked_in': "You're checked in",
              'no_show': 'Your appointment was marked missed',
              'completed': 'Your visit is complete',
            }[status]!;
            _notify(fmd['user_id'], 'appointments', text, clinic['name'] as String, '/appointments');
          }
          return _Res(200, {'ok': true});
        }
      case 'patients':
        final all = objs(ops['patients']);
        if (seg.length == 1 && m == 'GET') {
          final text = (q['q'] ?? '').trim().toLowerCase();
          final digits = text.replaceAll(RegExp(r'\D'), '');
          final flag = q['flag'] ?? '';
          return _Res(200, [
            for (final p in all)
              if ((text.isEmpty ||
                      (p['name'] as String).toLowerCase().contains(text) ||
                      (p['pid'] as String).toLowerCase().contains(text) ||
                      (digits.length >= 3 && (p['phone'] as String).contains(digits))) &&
                  (flag.isEmpty || strs(p['flags']).contains(flag)))
                _patientSummary(p),
          ]);
        }
        if (seg.length == 1 && m == 'POST') {
          final name = '${b['name'] ?? ''}'.trim();
          if (name.isEmpty) _invalid('Enter the patient\'s name');
          final phone = _phone('${b['phone']}');
          final dob = DateTime.tryParse('${b['dob']}');
          if (dob == null || dob.isAfter(DateTime.now()) || dob.year < 1900) _invalid('Enter a valid date of birth');
          if (!const ['F', 'M', 'O'].contains(b['sex'])) _invalid('Choose the sex');
          final p = <String, dynamic>{
            'id': _id('p'),
            'pid': 'FMD-${(500 + all.length).toString().padLeft(5, '0')}',
            'name': name,
            'sex': b['sex'],
            'dob': '${b['dob']}',
            'phone': phone,
            'language': 'English',
            'address': '',
            'referred_by': 'Walk-in',
            'alerts': <dynamic>[],
            'flags': <dynamic>[],
            'treatment': null,
            'consents': <dynamic>[],
            'timeline': <dynamic>[],
            'notes': <dynamic>[],
          };
          (ops['patients'] as List).add(p);
          return _Res(201, _patientSummary(p));
        }
        final p = all.where((p) => p['id'] == seg[1]).firstOrNull;
        if (p == null) _notFound('Patient not found');
        if (seg.length == 3 && seg[2] == 'notes' && m == 'POST') {
          if (!clinical) _forbid("Your role in this clinic doesn't allow this");
          final text = '${b['text'] ?? ''}'.trim();
          if (text.isEmpty || text.length > 2000) _invalid('Write the note (up to 2000 characters)');
          (p['notes'] as List).insert(0, <String, dynamic>{'date': _istToday, 'by': me['full_name'], 'text': text});
        }
        return _Res(200, {
          ..._patientSummary(p),
          for (final k in ['dob', 'language', 'address', 'referred_by', 'consents']) k: p[k],
          // The front desk needs alerts (allergies) and what visits happened, not what was found or done.
          'alerts': p['alerts'],
          'timeline': [
            for (final t in objs(p['timeline'])) clinical ? t : {...t, 'detail': ''},
          ],
          'notes': clinical ? p['notes'] : null,
        });
      case 'tasks':
        final tasks = ops['tasks'] as List;
        if (m == 'POST') {
          final title = '${b['title'] ?? ''}'.trim();
          if (title.isEmpty || title.length > 200) _invalid('Write the task (up to 200 characters)');
          tasks.insert(0, <String, dynamic>{
            'id': _id('t'),
            'title': title,
            'assignee': '${b['assignee'] ?? me['full_name']}',
            'due': 'today',
            'done': false,
          });
        } else if (m == 'PATCH' && seg.length == 2) {
          final t = objs(tasks).where((t) => t['id'] == seg[1]).firstOrNull;
          if (t == null) _notFound('Task not found');
          t['done'] = b['done'] == true;
        }
        return _Res(200, tasks);
    }
    _notFound('Not Found');
  }
}
