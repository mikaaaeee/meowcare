import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';

/// Forgot password, in two stages on one screen:
/// 1. Enter email → we send a 6-digit code
/// 2. Enter the code + a new password → password is changed, user is logged in
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  /// Pre-filled from the login screen, if the user had typed it there.
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _codeSent = false; // false = stage 1, true = stage 2
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // Stage 1
  Future<void> _sendCode() async {
    if (!_emailFormKey.currentState!.validate()) return;

    setState(() => _busy = true);
    try {
      await AuthService.sendPasswordResetCode(_email.text.trim());
      if (!mounted) return;
      setState(() => _codeSent = true);
      _showMessage('Code sent! Check your email (and spam folder).');
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Stage 2
  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;

    setState(() => _busy = true);
    try {
      await AuthService.verifyResetCode(
        email: _email.text.trim(),
        code: _code.text.trim(),
      );
      await AuthService.updatePassword(_password.text);
      if (!mounted) return;
      _showMessage('Password changed! You\'re now logged in.');
      // The user is logged in now, so AuthGate (behind this screen)
      // already shows their home. Go back to it.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _primaryButton(String label, VoidCallback onPressed) {
    return FilledButton(
      onPressed: _busy ? null : onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      child: _busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Icon(
                  _codeSent ? Icons.mark_email_read_outlined : Icons.lock_reset,
                  size: 56,
                  color: colors.primary,
                ),
                const SizedBox(height: 16),

                // ── Stage 1: email ─────────────────────────────────
                Form(
                  key: _emailFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _codeSent
                            ? 'We sent a code to:'
                            : 'Enter your email and we\'ll send you a code '
                                'to reset your password.',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _email,
                        enabled: !_codeSent,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (email.isEmpty) return 'Please enter your email';
                          if (!email.contains('@')) {
                            return 'That email doesn\'t look right';
                          }
                          return null;
                        },
                        onFieldSubmitted: (_) => _sendCode(),
                      ),
                      if (!_codeSent) ...[
                        const SizedBox(height: 20),
                        _primaryButton('Send code', _sendCode),
                      ],
                    ],
                  ),
                ),

                // ── Stage 2: code + new password ───────────────────
                if (_codeSent)
                  Form(
                    key: _resetFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _code,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 10,
                          decoration: const InputDecoration(
                            labelText: 'Code from the email',
                            prefixIcon: Icon(Icons.pin_outlined),
                            counterText: '',
                          ),
                          validator: (value) => (value == null ||
                                  value.trim().length < 6)
                              ? 'Enter the code from your email'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _password,
                          obscureText: _hidePassword,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            labelText: 'New password',
                            helperText: 'At least 6 characters',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                            ),
                          ),
                          validator: (value) =>
                              (value == null || value.length < 6)
                                  ? 'Password must be at least 6 characters'
                                  : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirm,
                          obscureText: _hidePassword,
                          decoration: const InputDecoration(
                            labelText: 'Confirm new password',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: (value) => value != _password.text
                              ? 'Passwords don\'t match'
                              : null,
                          onFieldSubmitted: (_) => _resetPassword(),
                        ),
                        const SizedBox(height: 20),
                        _primaryButton('Change password', _resetPassword),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    _codeSent = false;
                                    _code.clear();
                                  }),
                          child: const Text(
                            'Didn\'t get it? Use a different email or send again',
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
