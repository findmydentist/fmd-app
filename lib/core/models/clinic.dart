// Mirrors server/app/schemas/clinic.py.
import 'json.dart';

const roleLabels = {'owner': 'Owner', 'dentist': 'Dentist', 'receptionist': 'Receptionist'};

class Clinic {
  Clinic.fromJson(J j)
      : id = j['id'] as String,
        name = j['name'] as String,
        city = j['city'] as String,
        phone = j['phone'] as String,
        email = j['email'] as String?,
        gstin = j['gstin'] as String?;
  final String id, name, city, phone;
  final String? email, gstin;

  String get initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return words.take(2).map((w) => w[0].toUpperCase()).join();
  }
}

class Membership {
  Membership.fromJson(J j)
      : clinic = Clinic.fromJson(j['clinic'] as J),
        role = j['role'] as String;
  final Clinic clinic;
  final String role;
  bool get owner => role == 'owner';
}

class Member {
  Member.fromJson(J j)
      : userId = (j['user'] as J)['id'] as String,
        fullName = (j['user'] as J)['full_name'] as String,
        phone = (j['user'] as J)['phone'] as String,
        email = (j['user'] as J)['email'] as String?,
        role = j['role'] as String,
        status = j['status'] as String;
  final String userId, fullName, phone, role, status;
  final String? email;
  bool get active => status == 'active';
}

class Invite {
  Invite.fromJson(J j)
      : id = j['id'] as String,
        email = j['email'] as String,
        role = j['role'] as String,
        expiresAt = DateTime.parse(j['expires_at'] as String),
        url = j['url'] as String?;
  final String id, email, role;
  final DateTime expiresAt;

  /// Only on the create response: shown once.
  final String? url;
}

class InvitePreview {
  InvitePreview.fromJson(J j)
      : clinicName = j['clinic_name'] as String,
        clinicCity = j['clinic_city'] as String,
        role = j['role'] as String,
        emailHint = j['email_hint'] as String;
  final String clinicName, clinicCity, role, emailHint;
}

class SessionInfo {
  SessionInfo.fromJson(J j)
      : id = j['id'] as String,
        createdAt = DateTime.parse(j['created_at'] as String),
        lastSeenAt = DateTime.parse(j['last_seen_at'] as String),
        authMethod = j['auth_method'] as String,
        ip = j['ip'] as String?,
        userAgent = j['user_agent'] as String?,
        current = j['current'] as bool? ?? false;
  final String id, authMethod;
  final DateTime createdAt, lastSeenAt;
  final String? ip, userAgent;
  final bool current;
}
