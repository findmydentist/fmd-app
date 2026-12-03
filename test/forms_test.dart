// Widget tests: each form's validation, server error and busy states. Server answers are the real
// bodies recorded from the API (test/fixtures/api-recorded-session.json).
import 'dart:convert';
import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fmd_app/app/theme/tokens.dart';
import 'package:fmd_app/core/api/api_client.dart';
import 'package:fmd_app/core/api/api_error.dart';
import 'package:fmd_app/core/models/me.dart';
import 'package:fmd_app/core/state.dart';
import 'package:fmd_app/core/widgets/ui.dart';
import 'package:fmd_app/features/account/ui/edit_details_screen.dart';
import 'package:fmd_app/features/auth/ui/auth_screens.dart';
import 'package:fmd_app/features/auth/ui/code_screen.dart';
import 'package:fmd_app/features/dentist_profile/ui/registration_form.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_api.dart';

final truth = jsonDecode(File('test/fixtures/api-recorded-session.json').readAsStringSync()) as Map<String, dynamic>;
Map<String, dynamic> recorded(String k) => truth['errors'][k] as Map<String, dynamic>;
Map<String, dynamic> get meJson => truth['me_after_signup'] as Map<String, dynamic>;

/// Pumps [screen] at `/` with a fake API. Any other route renders `elsewhere: path`.
Future<FakeAdapter> pump(WidgetTester t, Widget screen, FakeAdapter api, {bool signedIn = false}) async {
  t.view.physicalSize = const Size(1080, 6000); // tall: every form fits without scrolling
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  api.routes.putIfAbsent(
    '/auth/me',
    () =>
        (o) => signedIn ? (200, meJson, {}) : (401, err('unauthorized', 'Not authenticated'), {}),
  );
  final client = ApiClient(baseUrl: 'http://api.test/api/v1', jar: CookieJar(), userAgent: 'FMD/test', adapter: api);
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => screen)],
    errorBuilder: (_, s) => Scaffold(body: Text('elsewhere: ${s.uri.path}')),
  );
  final container = ProviderContainer(overrides: [apiProvider.overrideWithValue(client)]);
  addTearDown(container.dispose);
  await t.runAsync(() => container.read(sessionProvider.future)); // the app's splash waits for this too
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: buildTheme(), routerConfig: router),
    ),
  );
  await t.pumpAndSettle();
  return api;
}

Future<void> tapText(WidgetTester t, String text) async {
  await t.ensureVisible(find.text(text).last);
  await t.tap(find.text(text).last);
  await t.pump();
}

Future<void> typeInto(WidgetTester t, String label, String value) async {
  final field = find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
    matching: find.byType(TextField),
  );
  await t.enterText(field.first, value);
}

void main() {
  group('Log in (A2)', () {
    testWidgets('empty and invalid identifiers are caught before any call', (t) async {
      final api = await pump(t, const LoginScreen(), FakeAdapter({}));
      await tapText(t, 'Send OTP');
      await t.pumpAndSettle();
      expect(find.text('Please fill out this field: Mobile Number / Email ID.'), findsOneWidget);
      await typeInto(t, 'Mobile Number / Email ID', '12345');
      await tapText(t, 'Send OTP');
      await t.pumpAndSettle();
      expect(find.text('Enter a valid 10-digit Indian mobile number, e.g. 98765 43210.'), findsOneWidget);
      await typeInto(t, 'Mobile Number / Email ID', 'a@b');
      await tapText(t, 'Send OTP');
      await t.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(api.calls.where((c) => c.contains('/auth/otp')), isEmpty);
    });

    testWidgets('shows the busy label, then the API message', (t) async {
      final api = await pump(
        t,
        const LoginScreen(),
        FakeAdapter({'/auth/otp': (o) => (404, recorded('login_unknown_phone'), {})}),
      );
      await typeInto(t, 'Mobile Number / Email ID', '98765 43210');
      await t.tap(find.text('Send OTP'));
      await t.pump();
      expect(find.text('Sending OTP…'), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text(recorded('login_unknown_phone')['error']['message'] as String), findsOneWidget);
      expect(api.calls.where((c) => c == 'POST /auth/otp').length, 1);
    });

    testWidgets('a wrong password shows the message and is never retried', (t) async {
      final api = await pump(
        t,
        const LoginScreen(),
        FakeAdapter({'/auth/login/password': (o) => (401, recorded('bad_login'), {})}),
      );
      await tapText(t, 'Login with password');
      await t.pumpAndSettle();
      await typeInto(t, 'Mobile Number / Email ID', '9876543210');
      await typeInto(t, 'Password', 'nope');
      await tapText(t, 'Login');
      await t.pumpAndSettle();
      expect(find.text('Incorrect mobile number, email or password'), findsOneWidget);
      expect(api.calls.where((c) => c.contains('/auth/login/password')).length, 1);
      expect(api.calls.where((c) => c.contains('/auth/refresh')), isEmpty);
    });
  });

  group('Register (A3)', () {
    Future<void> fill(WidgetTester t, {String pw = 'Smile#2026', String pw2 = 'Smile#2026'}) async {
      await typeInto(t, 'Full Name', 'Asha Rao');
      await typeInto(t, 'Mobile Number', '98765 43210');
      await typeInto(t, 'Create Password', pw);
      await typeInto(t, 'Confirm Password', pw2);
    }

    testWidgets('needs both boxes, a strong password and a match', (t) async {
      await pump(t, const RegisterScreen(), FakeAdapter({}));
      await fill(t);
      await tapText(t, 'Send OTP');
      await t.pumpAndSettle();
      expect(find.text('Please tick both boxes to confirm your age and accept the terms.'), findsOneWidget);
      await tapText(t, 'I confirm I am 18 years or older');
      await tapText(t, 'By signing up, I agree to the terms of use and privacy policy');
      await fill(t, pw: 'smile', pw2: 'smile');
      await tapText(t, 'Send OTP');
      await t.pumpAndSettle();
      expect(
        find.text('Password needs 8+ characters, an uppercase letter, a number, a special character.'),
        findsOneWidget,
      );
      await fill(t, pw2: 'Smile#2027');
      await tapText(t, 'Send OTP');
      await t.pumpAndSettle();
      expect(find.text("Passwords don't match"), findsOneWidget);
    });

    testWidgets('a taken number shows the server message', (t) async {
      await pump(
        t,
        const RegisterScreen(),
        FakeAdapter({'/auth/otp': (o) => (409, recorded('signup_phone_taken'), {})}),
      );
      await fill(t);
      await tapText(t, 'I confirm I am 18 years or older');
      await tapText(t, 'By signing up, I agree to the terms of use and privacy policy');
      await tapText(t, 'Send OTP');
      await t.pumpAndSettle();
      expect(find.text('An account with this mobile number already exists. Sign in instead.'), findsOneWidget);
    });

    testWidgets('the live checklist ticks as you type', (t) async {
      final semantics = t.ensureSemantics();
      await pump(t, const RegisterScreen(), FakeAdapter({}));
      await typeInto(t, 'Create Password', 'abc');
      await t.pump();
      expect(find.bySemanticsLabel('a lowercase letter, done'), findsOneWidget);
      expect(find.bySemanticsLabel('a number, not yet'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('Code screen (A5)', () {
    testWidgets('6 digits, the server message, and the resend timer', (t) async {
      await pump(
        t,
        Builder(
          builder: (c) {
            return CodeScreen(
              title: 'Enter OTP to log in',
              sentTo: '+919876543210',
              button: 'Login',
              onResend: () async {},
              onSubmit: (code) async => throw ApiError.fromResponse(400, recorded('wrong_otp')),
            );
          },
        ),
        FakeAdapter({}),
      );
      expect(find.text('Resend OTP in 30s'), findsOneWidget);
      await tapText(t, 'Login');
      await t.pumpAndSettle();
      expect(find.text('Enter the 6-digit OTP.'), findsOneWidget);
      await t.enterText(find.byType(TextField), '123456');
      await tapText(t, 'Login');
      await t.pumpAndSettle();
      expect(find.text('That OTP is wrong or has expired. Request a new one.'), findsOneWidget);
      await t.pump(const Duration(seconds: 31));
      expect(find.text('Resend OTP'), findsOneWidget);
    });
  });

  group('Registration form (B8)', () {
    testWidgets('council first, then the year rules, then the server', (t) async {
      final api = FakeAdapter({
        '/reference/dental-councils': (o) => (
          200,
          [
            {'code': 'KA', 'name': 'Karnataka State Dental Council'},
          ],
          {},
        ),
        '/me/dentist-profile': (o) => (422, recorded('registration_future_year'), {}),
      });
      await pump(
        t,
        Scaffold(
          body: ListView(children: [RegistrationForm(dp: null, onSaved: () {})]),
        ),
        api,
        signedIn: true,
      );
      await tapText(t, 'Save and continue');
      await t.pumpAndSettle();
      expect(find.text('Please select an item in the list: State Dental Council.'), findsOneWidget);
      await t.tap(find.text("Choose the council you're registered with"));
      await t.pumpAndSettle();
      await t.tap(find.text('Karnataka State Dental Council').last);
      await t.pumpAndSettle();
      await typeInto(t, 'Registration number', 'A-12345');
      await typeInto(t, 'Year of registration', '${DateTime.now().year + 1}');
      await tapText(t, 'Save and continue');
      await t.pumpAndSettle();
      expect(find.text("Registration year can't be in the future"), findsOneWidget);
      expect(api.calls.where((c) => c.contains('PUT')), isEmpty);
    });
  });

  group('Personal details (B6)', () {
    testWidgets('an incomplete address and a half emergency contact are caught', (t) async {
      final api = await pump(
        t,
        const EditDetailsScreen(),
        FakeAdapter({
          '/reference/indian-states': (o) => (
            200,
            [
              {'code': 'KA', 'name': 'Karnataka'},
            ],
            {},
          ),
          '/reference/countries': (o) => (200, ['IN'], {}),
        }),
        signedIn: true,
      );
      await typeInto(t, 'Town / city', 'Bengaluru');
      await tapText(t, 'Save changes');
      await t.pumpAndSettle();
      expect(find.text('Add the flat / house, state, PIN code to complete your address, or clear it.'), findsOneWidget);
      await typeInto(t, 'Town / city', '');
      await typeInto(t, 'Name (optional)', 'Ravi');
      await tapText(t, 'Save changes');
      await t.pumpAndSettle();
      expect(
        find.text('Add both a name and a mobile number for your emergency contact, or leave both empty.'),
        findsOneWidget,
      );
      expect(api.calls.where((c) => c.startsWith('PATCH')), isEmpty);
    });
  });

  testWidgets("a busy button can't be pressed twice", (t) async {
    var calls = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Btn(
            'Save',
            busyLabel: 'Saving…',
            onPressed: () async {
              calls++;
              await Future<void>.delayed(const Duration(milliseconds: 100));
            },
          ),
        ),
      ),
    );
    await t.tap(find.text('Save'));
    await t.pump();
    expect(find.text('Saving…'), findsOneWidget);
    await t.tap(find.text('Saving…'));
    await t.pump(const Duration(milliseconds: 200));
    expect(calls, 1);
    expect(find.text('Save'), findsOneWidget);
  });

  test('the recorded MeRead parses', () {
    final me = Me.fromJson(meJson);
    expect(me.phone, startsWith('+91'));
  });
}
