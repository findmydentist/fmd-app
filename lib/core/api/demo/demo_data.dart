import 'dart:convert';

import '../../models/json.dart';
import '../../rules/rules.dart' as rules;

/// Where the app keeps the demo's changes.
const demoStateKey = 'fmd_demo_state_v3'; // bump when data/accounts.json changes shape or content

/// Reads one file from data/ (the app uses rootBundle, tests read from disk).
typedef DemoLoader = Future<String> Function(String path);

/// The read-only demo data in data/ (see data/README.md).
class DemoData {
  DemoData._(
    this.business,
    this.scholar,
    this.explore,
    this.recordSeed,
    this.clinicSeed,
    this.locations,
    this.seed,
    this.ref,
    this.profiles,
    this.cards,
    this.searches,
    this.suggest,
    this.address,
    this._languages,
    this._common,
  );

  /// data/business.json and data/scholar.json: Phases 7 and 8.
  final J business, scholar;

  /// data/explore.json: Phase 6 posts, moments, clips, topics and chats.
  final J explore;

  /// data/records.json: Phase 4 health records of one demo patient.
  final J recordSeed;

  /// data/clinic.json: Phase 3 patients, a day's plan and tasks for the demo clinic.
  final J clinicSeed;

  /// public_id → {name, area, address, city, pincode} (backend test directory).
  final Map<String, J> locations;
  final String seed; // data/accounts.json, copied into DemoDb on first run
  final J ref;
  final Map<String, J> profiles, cards, searches;
  final Map<String, List<J>> suggest;
  final Map<String, List<dynamic>> address;
  final List<rules.LangRow> _languages;
  final List<String> _common;

  static Future<DemoData> load(DemoLoader read) async {
    Future<J> json(String f) async => jsonDecode(await read('data/$f')) as J;
    final dentists = await json('dentists.json');
    final lang = await json('languages.json');
    Map<String, J> byKey(Object? m) => (m as Map).map((k, v) => MapEntry(k as String, v as J));
    return DemoData._(
      await json('business.json'),
      await json('scholar.json'),
      await json('explore.json'),
      await json('records.json'),
      await json('clinic.json'),
      byKey(await json('locations.json')),
      await read('data/accounts.json'),
      await json('reference.json'),
      byKey(dentists['profiles']),
      byKey(dentists['cards']),
      byKey(await json('searches.json')),
      (await json('suggest.json')).map((k, v) => MapEntry(k, objs(v))),
      (await json('address.json')).map((k, v) => MapEntry(k, v as List)),
      [
        for (final l in lang['all'] as List)
          (l[0] as String, l[1] as String, l[2] as String?, (l[3] as List).cast<String>()),
      ],
      strs(lang['common']),
    );
  }

  Map<String, String> _names(String k) => {for (final o in objs(ref[k])) o['code'] as String: o['name'] as String};
  late final councils = _names('dental_councils');
  late final states = _names('indian_states');
  late final specialties = _names('mds_specialties');
  late final practiceAreas = _names('practice_areas');
  late final treatmentNames = _names('treatments');
  late final colleges = {
    for (final p in profiles.values)
      for (final d in objs(p['degrees'])) d['institute'] as String,
  }.toList()..sort();

  J _option(rules.LangRow l) => {'code': l.$1, 'name': l.$2, 'native': l.$3};
  J? languageOption(String code) => _languages.where((l) => l.$1 == code).map(_option).firstOrNull;

  /// GET /reference/languages: the ported search, same order as the server's.
  List<J> searchLanguages(String q, int limit) =>
      rules.searchLanguages(_languages, _common, q, limit).map(_option).toList();
}

/// The demo's changeable state (accounts, clinics, sessions), kept between app starts.
class DemoDb {
  DemoDb(this.state, this._write);

  final J state;
  final Future<void> Function(String json) _write;

  /// Back to data/accounts.json.
  Future<void> reset(String seed) async {
    state
      ..clear()
      ..addAll(jsonDecode(seed) as J);
    _addTables(state);
    await save();
  }

  static void _addTables(J state) {
    for (final k in ['sessions', 'otps', 'proofs', 'challenges']) {
      state[k] ??= <String, dynamic>{};
    }
  }

  static Future<DemoDb> open(
    DemoData data, {
    Future<String?> Function()? read,
    Future<void> Function(String json)? write,
  }) async {
    final saved = await read?.call();
    final state = jsonDecode(saved ?? data.seed) as J;
    _addTables(state);
    return DemoDb(state, write ?? (_) async {});
  }

  Future<void> save() => _write(jsonEncode(state));
}
