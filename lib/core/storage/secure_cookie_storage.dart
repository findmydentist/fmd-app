import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// cookie_jar's [Storage] backed by the platform keystore, so `fmd_access` / `fmd_refresh`
/// never sit in plain files (docs/02-backend.md Blocker 2, option a).
class SecureCookieStorage implements Storage {
  SecureCookieStorage([FlutterSecureStorage? storage])
      : _s = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _s;
  static const _prefix = 'fmd_cookies.';

  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {}

  @override
  Future<String?> read(String key) => _s.read(key: '$_prefix$key');

  @override
  Future<void> write(String key, String value) => _s.write(key: '$_prefix$key', value: value);

  @override
  Future<void> delete(String key) => _s.delete(key: '$_prefix$key');

  @override
  Future<void> deleteAll(List<String> keys) async {
    for (final k in keys) {
      await delete(k);
    }
  }
}
