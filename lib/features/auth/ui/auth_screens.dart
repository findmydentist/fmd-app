import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/config.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/rules/rules.dart' as rules;
import '../../../core/state.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';
import '../data/auth_repository.dart';
import 'code_screen.dart';
import 'demo_box.dart';

String fillOut(String label) => 'Please fill out this field: $label.';

/// Shown on A1 and above the auth forms.
class _Logo extends StatelessWidget {
  const _Logo({this.size = 56});
  final double size;
  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/img/logo-fmd.webp', height: size, semanticLabel: 'FindMyDentist');
}

class _AuthTabs extends StatelessWidget {
  const _AuthTabs(this.index);
  final int index;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Segmented(
      tabs: const ['Login', 'Register'],
      index: index,
      onChanged: (i) => i == index ? null : context.go(i == 0 ? '/login' : '/register'),
    ),
  );
}

/// Signed-out form page: logo on top, centred column.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.children, this.back = false});
  final List<Widget> children;
  final bool back;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(T.pad, 8, T.pad, 32),
        children: [
          Row(
            children: [
              if (back)
                RoundIconButton(
                  'back',
                  label: 'Back',
                  onTap: () => context.canPop() ? context.pop() : context.go('/welcome'),
                )
              else
                const SizedBox(height: 44),
              const Spacer(),
              const _Logo(size: 34),
              const Spacer(),
              const SizedBox(width: 44),
            ],
          ),
          const Gap(18),
          ...children,
        ],
      ),
    ),
  );
}

// ───────────────────────────── A1 Welcome ─────────────────────────────

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(T.pad, 32, T.pad, 24),
        children: [
          const Align(alignment: Alignment.centerLeft, child: _Logo(size: 64)),
          const Gap(28),
          Semantics(
            header: true,
            child: Text('Dental care you can trust, a tap away.', style: T.title.copyWith(fontSize: 30)),
          ),
          const Gap(20),
          // "Book appointments and keep your records…" dropped: no booking yet (owner, 29 Nov 2026).
          for (final p in const [
            'Find verified dentists and clinics near you',
            'Dentists: build your professional profile',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(color: T.soft, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: const FmdIcon('check', size: 15, color: T.accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(p, style: T.body.copyWith(fontSize: 15))),
                ],
              ),
            ),
          const Gap(28),
          Btn('Log in', onPressed: () => context.push('/login')),
          const Gap(10),
          Btn.secondary('Create account', onPressed: () => context.push('/register')),
          const Gap(14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Are you a dentist? ', style: T.bodyMuted),
                  LinkText('Register here', onTap: () => context.push('/register/dentist')),
                ],
              ),
              LinkText('Find a dentist', onTap: () => context.push('/browse')),
            ],
          ),
          if (Config.demo) const DemoLinks(),
        ],
      ),
    ),
  );
}

// ───────────────────────────── A2 Log in ─────────────────────────────

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _otp = true;
  final _id = TextEditingController();
  final _pw = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    if (ref.read(sessionProvider.notifier).expired) _error = ApiError.sessionEndedMessage;
  }

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  AuthRepository get _repo => ref.read(authRepoProvider);

  Future<void> _signedIn() => ref.read(sessionProvider.notifier).reload();

  Future<void> _sendOtp() async {
    if (_id.text.trim().isEmpty) return setState(() => _error = fillOut('Mobile Number / Email ID'));
    final r = rules.resolveIdentifier(_id.text);
    if (r.problem != null) return setState(() => _error = r.problem);
    setState(() => _error = null);
    try {
      await _repo.sendOtp(r.identifier, 'login');
    } catch (e) {
      return setState(() => _error = ApiError.from(e).message);
    }
    if (!mounted) return;
    await CodeScreen.open(
      context,
      title: 'Enter OTP to log in',
      sentTo: r.identifier,
      button: 'Login',
      onResend: () => _repo.sendOtp(r.identifier, 'login'),
      onSubmit: (code) async {
        await _repo.loginWithOtp(r.identifier, code);
        await _signedIn();
      },
    );
  }

  Future<void> _loginPassword() async {
    final login = _id.text.trim();
    if (login.isEmpty) return setState(() => _error = fillOut('Mobile Number / Email ID'));
    if (_pw.text.isEmpty) return setState(() => _error = fillOut('Password'));
    // Sent as typed, like the web's LoginForm: the server normalises (auth_service._find).
    setState(() => _error = null);
    String? challenge;
    try {
      challenge = await _repo.loginWithPassword(login, _pw.text);
    } catch (e) {
      return setState(() => _error = ApiError.from(e).message);
    }
    if (challenge == null) return _signedIn();
    if (!mounted) return;
    await CodeScreen.open(
      context,
      title: 'Two-factor verification',
      sentTo: 'your mobile',
      button: 'Verify & log in',
      onSubmit: (code) async {
        await _repo.verifyMfa(challenge!, code);
        await _signedIn();
      },
    );
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    children: [
      const _AuthTabs(0),
      Heading(
        'Welcome back',
        sub: _otp
            ? "We'll send a one-time password to your mobile or email."
            : 'Sign in with your mobile number or email.',
      ),
      AutofillGroup(
        child: Column(
          children: [
            Field(
              label: 'Mobile Number / Email ID',
              controller: _id,
              hint: _otp ? '98765 43210 or you@example.com' : '98765 43210',
              keyboard: TextInputType.emailAddress,
              autofill: const [AutofillHints.username],
              action: _otp ? TextInputAction.done : TextInputAction.next,
            ),
            if (!_otp)
              PasswordField(
                controller: _pw,
                trailing: Align(
                  alignment: Alignment.centerRight,
                  child: LinkText('Forgot password?', onTap: () => context.push('/forgot')),
                ),
              ),
          ],
        ),
      ),
      ErrorBox(_error),
      _otp
          ? Btn('Send OTP', busyLabel: 'Sending OTP…', onPressed: _sendOtp)
          : Btn('Login', busyLabel: 'Please wait…', onPressed: _loginPassword),
      const Gap(6),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          LinkText(
            _otp ? 'Login with password' : 'Login with OTP instead',
            onTap: () => setState(() {
              _otp = !_otp;
              _error = null;
            }),
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('New to FMD? ', style: T.bodyMuted),
              LinkText('Register', onTap: () => context.go('/register')),
            ],
          ),
        ],
      ),
      if (Config.demo)
        DemoAccounts(
          onPick: (mobile, password) => setState(() {
            _id.text = mobile;
            _pw.text = password;
            _error = null;
          }),
        ),
    ],
  );
}

// ───────────────────────────── A3 / A4 Register ─────────────────────────────

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.dentist = false});
  final bool dentist;
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _offers = false, _age = false, _terms = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _mobile, _pw, _pw2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    final name = _name.text.trim();
    for (final (v, l) in [
      (name, 'Full Name'),
      (_mobile.text, 'Mobile Number'),
      (_pw.text, 'Create Password'),
      (_pw2.text, 'Confirm Password'),
    ]) {
      if (v.trim().isEmpty) return setState(() => _error = fillOut(l));
    }
    if (!_age || !_terms) {
      return setState(() => _error = 'Please tick both boxes to confirm your age and accept the terms.');
    }
    final problem =
        rules.phoneProblem(_mobile.text) ??
        rules.passwordProblem(_pw.text) ??
        (_pw2.text != _pw.text ? "Passwords don't match" : null);
    if (problem != null) return setState(() => _error = problem);
    final phone = rules.toPhone(_mobile.text);
    final repo = ref.read(authRepoProvider);
    setState(() => _error = null);
    try {
      await repo.sendOtp(phone, 'signup');
    } catch (e) {
      return setState(() => _error = ApiError.from(e).message);
    }
    if (!mounted) return;
    await CodeScreen.open(
      context,
      title: 'Verify your mobile number',
      sentTo: phone,
      button: 'Verify & create account',
      onResend: () => repo.sendOtp(phone, 'signup'),
      onSubmit: (code) async {
        await repo.register(
          fullName: name,
          phone: phone,
          password: _pw.text,
          otp: code,
          marketing: _offers,
          dentist: widget.dentist,
        );
        await ref.read(sessionProvider.notifier).reload();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dentist;
    return AuthPage(
      children: [
        const _AuthTabs(1),
        Semantics(header: true, child: Text(d ? 'Join FMD as a dentist' : 'Join FMD', style: T.title)),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(d ? 'Not a dentist? ' : 'Are you a dentist? ', style: T.bodyMuted),
            LinkText('Register here', onTap: () => context.go(d ? '/register' : '/register/dentist')),
          ],
        ),
        const Gap(10),
        AutofillGroup(
          child: Column(
            children: [
              Field(
                label: 'Full Name',
                controller: _name,
                maxLength: 200,
                autofill: const [AutofillHints.name],
                capitalization: TextCapitalization.words,
              ),
              PhoneField(controller: _mobile),
              PasswordField(controller: _pw, label: 'Create Password', checklist: true, newPassword: true),
              PasswordField(controller: _pw2, label: 'Confirm Password', newPassword: true),
            ],
          ),
        ),
        CheckRow(
          value: _offers,
          onChanged: (v) => setState(() => _offers = v),
          label: const Text('Receive relevant offers and promotional communication from FMD'),
        ),
        CheckRow(
          value: _age,
          onChanged: (v) => setState(() => _age = v),
          label: const Text('I confirm I am 18 years or older'),
        ),
        CheckRow(
          value: _terms,
          onChanged: (v) => setState(() => _terms = v),
          label: const Text('By signing up, I agree to the terms of use and privacy policy'),
        ),
        const Gap(12),
        ErrorBox(_error),
        Btn('Send OTP', busyLabel: 'Sending OTP…', onPressed: _send),
      ],
    );
  }
}

// ───────────────────────────── A6 Forgot password ─────────────────────────────

class ForgotScreen extends ConsumerStatefulWidget {
  const ForgotScreen({super.key});
  @override
  ConsumerState<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends ConsumerState<ForgotScreen> {
  final _id = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_id.text.trim().isEmpty) return setState(() => _error = fillOut('Mobile Number / Email ID'));
    final r = rules.resolveIdentifier(_id.text);
    if (r.problem != null) return setState(() => _error = r.problem);
    final repo = ref.read(authRepoProvider);
    setState(() => _error = null);
    try {
      await repo.sendOtp(r.identifier, 'reset_password');
    } catch (e) {
      return setState(() => _error = ApiError.from(e).message);
    }
    if (!mounted) return;
    String? proof;
    final ok = await CodeScreen.open(
      context,
      title: "Verify it's you",
      sentTo: r.identifier,
      button: 'Continue',
      onResend: () => repo.sendOtp(r.identifier, 'reset_password'),
      onSubmit: (code) async => proof = await repo.verifyResetCode(r.identifier, code),
    );
    if (ok && proof != null && mounted) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => _NewPasswordScreen(r.identifier, proof!)));
    }
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    back: true,
    children: [
      const Heading(
        'Forgot password?',
        sub: "Enter your registered mobile number or email and we'll send you an OTP to reset it.",
      ),
      Field(
        label: 'Mobile Number / Email ID',
        controller: _id,
        hint: '98765 43210 or you@example.com',
        keyboard: TextInputType.emailAddress,
        autofill: const [AutofillHints.username],
      ),
      ErrorBox(_error),
      Btn('Send OTP', busyLabel: 'Sending OTP…', onPressed: _send),
      const Gap(10),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Remembered it? ', style: T.bodyMuted),
          LinkText('Back to login', onTap: () => context.go('/login')),
        ],
      ),
    ],
  );
}

class _NewPasswordScreen extends ConsumerStatefulWidget {
  const _NewPasswordScreen(this.identifier, this.proof);
  final String identifier, proof;
  @override
  ConsumerState<_NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<_NewPasswordScreen> {
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  String? _error;
  bool _done = false;

  @override
  void dispose() {
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = rules.passwordProblem(_pw.text) ?? (_pw2.text != _pw.text ? "Passwords don't match" : null);
    if (problem != null) return setState(() => _error = problem);
    setState(() => _error = null);
    try {
      await ref.read(authRepoProvider).resetPassword(widget.identifier, widget.proof, _pw.text);
      setState(() => _done = true);
    } catch (e) {
      setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => _done
      ? AuthPage(
          children: [
            const Heading(
              'Password changed',
              sub: "For your security, you've been signed out on all devices. Log in with your new password.",
            ),
            Btn('Go to login', onPressed: () => context.go('/login')),
          ],
        )
      : AuthPage(
          back: true,
          children: [
            const Heading('Set a new password'),
            AutofillGroup(
              child: Column(
                children: [
                  PasswordField(controller: _pw, label: 'New Password', checklist: true, newPassword: true),
                  PasswordField(controller: _pw2, label: 'Confirm Password', newPassword: true),
                ],
              ),
            ),
            ErrorBox(_error),
            Btn('Save new password', busyLabel: 'Saving…', onPressed: _save),
          ],
        );
}
