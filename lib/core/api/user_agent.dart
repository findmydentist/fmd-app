import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// `FMD/<version> (<OS> <version>; <device>)`, so "Devices" can name the app session
/// (docs/02-backend.md Blocker 5).
Future<String> buildUserAgent() async {
  var version = '1.0';
  var os = Platform.operatingSystem;
  var device = 'Unknown';
  try {
    version = (await PackageInfo.fromPlatform()).version;
    final info = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final a = await info.androidInfo;
      os = 'Android ${a.version.release}';
      device = '${a.manufacturer} ${a.model}'.trim();
    } else if (Platform.isIOS) {
      final i = await info.iosInfo;
      os = 'iOS ${i.systemVersion}';
      device = i.utsname.machine;
    }
  } catch (_) {
    // Keep the defaults; a UA is never worth failing start-up over.
  }
  return 'FMD/$version ($os; $device)';
}
