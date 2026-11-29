part of 'demo_backend.dart';

// Phase 4 (no backend yet, docs/apis-phase4.md): the patient's health records, time-limited sharing and
// access history. The rules live here: private by default; a share lasts 7 or 30 days and can be ended at
// once; every time someone else opens a record it is written down; the clinic's front desk gets nothing.

const _recordTypes = ['xray', 'report', 'plan', 'prescription', 'photo', 'invoice', 'other'];
const _maxRecordBytes = 5 * 1024 * 1024;

extension DemoRecords on DemoBackend {
  J get _vaults => (_s['vaults'] ??= <String, dynamic>{}) as J;

  J _vault(String userId) => _vaults.putIfAbsent(userId, () {
    final seed = data.recordSeed;
    final now = DateTime.now().toUtc();
    final records = <dynamic>[
      if (userId == seed['owner'])
        for (final r in objs(seed['records']))
          <String, dynamic>{
            ...r,
            'date': now.subtract(Duration(days: r['days_ago'] as int)).toIso8601String().substring(0, 10),
            'size': 184320,
          }..remove('days_ago'),
    ];
    return <String, dynamic>{
      'records': records,
      'shares': <dynamic>[],
      'events': <dynamic>[
        for (final r in records)
          <String, dynamic>{
            'record_id': (r as Map)['id'],
            'at': '${r['date']}T11:00:00Z',
            'who': r['clinic'] ?? 'You',
            'what': 'added',
          },
      ],
    };
  }) as J;

  bool _active(J share) =>
      share['revoked_at'] == null && DateTime.parse(share['expires_at'] as String).isAfter(DateTime.now());

  J _recordRead(J vault, J r) => {
    for (final k in ['id', 'title', 'type', 'date', 'clinic', 'dentist', 'note', 'source', 'mime', 'size']) k: r[k],
    'shared': objs(vault['shares']).any((s) => _active(s) && strs(s['record_ids']).contains(r['id'])),
  };

  void _logAccess(J vault, String recordId, String who, String what) =>
      (vault['events'] as List).add(<String, dynamic>{'record_id': recordId, 'at': _now(), 'who': who, 'what': what});

  J _shareRead(J s) => {...s, 'state': s['revoked_at'] != null ? 'stopped' : (_active(s) ? 'active' : 'expired')};

  Future<Uint8List> _recordBytes(J r) async {
    if (r['data'] != null) return base64Decode(r['data'] as String);
    final bytes = await asset?.call('data/records/${r['asset']}.webp');
    if (bytes == null) _notFound('File not found');
    return bytes;
  }

  /// Dentists and clinics a patient can share with: the demo clinics, then listed dentists.
  List<J> _recipients(String text) {
    final t = text.trim().toLowerCase();
    return [
      for (final c in _clinics)
        if (t.isEmpty || (c['name'] as String).toLowerCase().contains(t))
          {'kind': 'clinic', 'id': c['id'], 'name': c['name'], 'detail': c['city']},
      if (t.length >= 2)
        for (final card in _cards().values.where((x) => (x['name'] as String).toLowerCase().contains(t)).take(5))
          {
            'kind': 'dentist',
            'id': card['public_id'],
            'name': rules.drName(card['name'] as String),
            'detail': strs(card['specialties']).firstOrNull ?? 'Dentist',
          },
    ];
  }

  Future<_Res> _recordRoutes(String m, List<String> seg, Map<String, String> q, J me, RequestOptions o) async {
    final vault = _vault(me['id'] as String);
    final records = vault['records'] as List;
    if (seg.isEmpty && m == 'GET') {
      final list = [for (final r in objs(records)) _recordRead(vault, r)]
        ..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
      return _Res(200, list);
    }
    if (seg.isEmpty && m == 'POST') {
      final form = o.data as FormData;
      final field = {for (final f in form.fields) f.key: f.value};
      final file = form.files.firstOrNull?.value;
      if (file == null) _invalid('Field required: file');
      if (file.length > _maxRecordBytes) _bad('That file is over 5 MB. Try a smaller one.');
      final name = (file.filename ?? '').toLowerCase();
      if (!RegExp(r'\.(pdf|jpe?g|png|webp)$').hasMatch(name)) _bad('Add a PDF, JPG, PNG or WebP file.');
      final title = (field['title'] ?? '').trim();
      if (title.isEmpty || title.length > 120) _invalid('Give the record a title');
      if (!_recordTypes.contains(field['type'])) _invalid('Choose the type of record');
      final r = <String, dynamic>{
        'id': _id('rec'),
        'title': title,
        'type': field['type'],
        'date': _today(),
        'clinic': null,
        'dentist': null,
        'note': null,
        'source': 'you',
        'mime': name.endsWith('.pdf') ? 'application/pdf' : 'image/jpeg',
        'size': file.length,
        'data': base64Encode(await _readAll(file)),
      };
      records.add(r);
      _logAccess(vault, r['id'] as String, 'You', 'added');
      return _Res(201, _recordRead(vault, r));
    }
    if (seg.length == 1 && seg[0] == 'recipients') return _Res(200, _recipients(q['q'] ?? ''));
    final r = objs(records).where((r) => r['id'] == seg.firstOrNull).firstOrNull;
    if (r == null) _notFound('Record not found');
    if (seg.length == 2 && seg[1] == 'file') return _Res(200, await _recordBytes(r));
    if (m == 'GET') {
      return _Res(200, {
        ..._recordRead(vault, r),
        'access': [for (final e in objs(vault['events']).where((e) => e['record_id'] == r['id'])) e].reversed.toList(),
      });
    }
    if (m == 'DELETE') {
      if (r['source'] != 'you') _forbid("Records from a clinic can't be deleted here.");
      records.removeWhere((x) => (x as Map)['id'] == r['id']);
      for (final s in objs(vault['shares'])) {
        (s['record_ids'] as List).remove(r['id']);
      }
      return _Res(204);
    }
    _notFound('Not Found');
  }

  _Res _shareRoutes(String m, List<String> seg, J b, J me) {
    final vault = _vault(me['id'] as String);
    final shares = vault['shares'] as List;
    if (seg.isEmpty && m == 'GET') return _Res(200, [for (final s in objs(shares).reversed) _shareRead(s)]);
    if (seg.isEmpty && m == 'POST') {
      final to = _recipients('${b['recipient_name'] ?? ''}')
          .where((x) => x['id'] == b['recipient_id'] && x['kind'] == b['recipient_kind'])
          .firstOrNull;
      if (to == null) _invalid('Choose who to share with.');
      final mine = {for (final r in objs(vault['records'])) r['id']};
      final ids = strs(b['record_ids']).where(mine.contains).toList();
      if (ids.isEmpty) _invalid('Choose at least one record to share.');
      final days = b['days'];
      if (days != 7 && days != 30) _invalid('Share for 7 or 30 days.');
      final s = <String, dynamic>{
        'id': _id('share'),
        'recipient_kind': to['kind'],
        'recipient_id': to['id'],
        'recipient_name': to['name'],
        'record_ids': ids,
        'note': '${b['note'] ?? ''}'.trim().isEmpty ? null : '${b['note']}'.trim(),
        'created_at': _now(),
        'expires_at': DateTime.now().toUtc().add(Duration(days: days as int)).toIso8601String(),
        'revoked_at': null,
      };
      shares.add(s);
      final target = s['recipient_kind'] == 'clinic'
          ? _clinics.where((c) => c['id'] == s['recipient_id']).firstOrNull
          : _clinicOfDentist(s['recipient_id'] as String);
      if (target != null) {
        _notifyClinic(
          target,
          'records',
          'A patient shared records with you',
          '${me['full_name']}',
          '/clinic-shared',
          roles: ['owner', 'dentist'],
        );
      }
      for (final id in ids) {
        _logAccess(vault, id, 'You', 'shared with ${to['name']}');
      }
      return _Res(201, _shareRead(s));
    }
    if (m == 'DELETE' && seg.length == 1) {
      final s = objs(shares).where((s) => s['id'] == seg[0]).firstOrNull;
      if (s == null) _notFound('Share not found');
      if (s['revoked_at'] == null) {
        s['revoked_at'] = _now();
        for (final id in strs(s['record_ids'])) {
          _logAccess(vault, id, 'You', 'stopped sharing with ${s['recipient_name']}');
        }
      }
      return _Res(204);
    }
    _notFound('Not Found');
  }

  /// Active shares addressed to this clinic or to one of its dentists.
  Future<_Res> _sharedWithClinic(String m, J clinic, List<String> seg, J me) async {
    if (_member(clinic, me)['role'] == 'receptionist') _forbid("Your role in this clinic doesn't allow this");
    final dentistIds = {
      for (final x in objs(clinic['members']).where((x) => x['status'] == 'active' && x['role'] != 'receptionist'))
        (_accounts.where((a) => a['id'] == x['user_id']).firstOrNull?['dentist_profile'] as J?)?['public_id'],
    }..remove(null);
    bool forUs(J s) =>
        s['recipient_kind'] == 'clinic' ? s['recipient_id'] == clinic['id'] : dentistIds.contains(s['recipient_id']);
    final incoming = <(J, J, J)>[
      for (final MapEntry(key: userId, value: vault) in _vaults.entries)
        for (final s in objs((vault as J)['shares']))
          if (_active(s) && forUs(s)) (_accounts.firstWhere((a) => a['id'] == userId), vault, s),
    ];
    if (seg.isEmpty) {
      return _Res(200, [
        for (final (patient, vault, s) in incoming)
          {
            'id': s['id'],
            'patient_name': patient['full_name'],
            'note': s['note'],
            'expires_at': s['expires_at'],
            'records': [
              for (final r in objs(vault['records']).where((r) => strs(s['record_ids']).contains(r['id'])))
                _recordRead(vault, r),
            ],
          },
      ]);
    }
    // {share}/records/{record}/file: checked on every open, and written to the patient's history.
    if (seg.length == 4 && seg[1] == 'records' && seg[3] == 'file') {
      final found = incoming.where((x) => x.$3['id'] == seg[0]).firstOrNull;
      if (found == null || !strs(found.$3['record_ids']).contains(seg[2])) {
        _notFound('This is no longer shared with you.');
      }
      final r = objs(found.$2['records']).firstWhere((r) => r['id'] == seg[2]);
      _logAccess(found.$2, seg[2], '${me['full_name']} (${clinic['name']})', 'viewed');
      _notify(
        found.$1['id'],
        'records',
        'A record you shared was opened',
        clinic['name'] as String,
        '/record/${seg[2]}',
      );
      return _Res(200, await _recordBytes(r));
    }
    _notFound('Not Found');
  }
}
