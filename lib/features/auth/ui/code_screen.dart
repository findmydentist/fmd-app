import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/config.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/api/api_error.dart';
import '../../../core/widgets/scaffolds.dart';
import '../../../core/widgets/ui.dart';

/// A5: the shared 6-digit code screen. Pushed on top of whatever asked for the code.
class CodeScreen extends StatefulWidget {
  const CodeScreen({
    super.key,
    required this.title,
    required this.sentTo,
    required this.button,
    required this.onSubmit,
    this.onResend,
    this.busyLabel = 'Verifying…',
  });

  final String title, sentTo, button, busyLabel;

  /// Throws [ApiError] to show its message; returns normally when done (the caller navigates).
  final Future<void> Function(String code) onSubmit;
  final Future<void> Function()? onResend;

  /// Pushes the screen; completes with true when [onSubmit] succeeded.
  static Future<bool> open(
    BuildContext context, {
    required String title,
    required String sentTo,
    required String button,
    required Future<void> Function(String code) onSubmit,
    Future<void> Function()? onResend,
  }) async =>
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              CodeScreen(title: title, sentTo: sentTo, button: button, onSubmit: onSubmit, onResend: onResend),
        ),
      ) ??
      false;

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  final _code = TextEditingController();
  String? _error;
  int _left = 30;
  Timer? _timer;
  final _submitKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    setState(() => _left = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _left = _left > 0 ? _left - 1 : 0);
      if (_left == 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      return setState(() => _error = 'Enter the 6-digit OTP.');
    }
    setState(() => _error = null);
    try {
      await widget.onSubmit(code);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  Future<void> _resend() async {
    if (_left > 0 || widget.onResend == null) return;
    try {
      await widget.onResend!();
      _code.clear();
      setState(() => _error = null);
      _start();
      if (mounted) toast(context, 'We sent a new OTP.');
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) => PushedPage(
    title: '',
    children: [
      Heading(widget.title),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text.rich(
            TextSpan(
              text: "We've sent a 6-digit OTP to ",
              style: T.bodyMuted,
              children: [
                TextSpan(
                  text: widget.sentTo,
                  style: const TextStyle(color: T.fg, fontWeight: FontWeight.w700),
                ),
                const TextSpan(text: '. '),
              ],
            ),
          ),
          LinkText('Change', onTap: () => Navigator.of(context).pop(false)),
        ],
      ),
      const Gap(12),
      if (Config.demo) const Notice('Demo: the OTP is 123456.'),
      AutofillGroup(child: OtpField(controller: _code)),
      ErrorBox(_error),
      Btn(widget.button, key: _submitKey, busyLabel: widget.busyLabel, onPressed: _submit),
      const Gap(8),
      Center(
        child: _left > 0
            ? Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Resend OTP in ${_left}s', style: T.bodyMuted),
              )
            : LinkText('Resend OTP', onTap: _resend, align: Alignment.center),
      ),
    ],
  );
}
