import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth/auth_repository.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_chrome.dart';
import '../../theme/bauhaus_theme.dart';

enum _AuthMode { signIn, signUp, reset }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  _AuthMode _mode = _AuthMode.signIn;
  bool _busy = false;
  bool _hidePassword = true;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final auth = ref.read(authRepositoryProvider);
    try {
      switch (_mode) {
        case _AuthMode.signIn:
          await auth.signIn(email: _email.text, password: _password.text);
        case _AuthMode.signUp:
          await auth.signUp(email: _email.text, password: _password.text);
        case _AuthMode.reset:
          await auth.sendPasswordReset(_email.text);
          if (mounted) {
            setState(() => _message = StringsSv.resetSent);
            _mode = _AuthMode.signIn;
          }
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _message = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReset = _mode == _AuthMode.reset;
    final isSignUp = _mode == _AuthMode.signUp;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BauhausTopStripe(),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(BauhausSpacing.xl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                    Text(
                      StringsSv.appTitle,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: BauhausColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      StringsSv.authIntro,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: StringsSv.email,
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty || !email.contains('@')) {
                          return StringsSv.emailRequired;
                        }
                        return null;
                      },
                    ),
                    if (!isReset) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: _hidePassword,
                        autofillHints: isSignUp
                            ? const [AutofillHints.newPassword]
                            : const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: StringsSv.password,
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _hidePassword = !_hidePassword,
                            ),
                            icon: Icon(
                              _hidePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                        validator: (value) {
                          final password = value ?? '';
                          if (password.isEmpty) return StringsSv.passwordRequired;
                          if (_mode == _AuthMode.signUp && password.length < 8) {
                            return StringsSv.passwordTooShort;
                          }
                          return null;
                        },
                      ),
                    ],
                    if (isSignUp) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _hidePassword,
                        decoration: const InputDecoration(
                          labelText: StringsSv.confirmPassword,
                        ),
                        validator: (value) {
                          if (value != _password.text) {
                            return StringsSv.passwordMismatch;
                          }
                          return null;
                        },
                      ),
                    ],
                    if (_message != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _message!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: BauhausColors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(
                        isReset
                            ? StringsSv.sendReset
                            : isSignUp
                                ? StringsSv.signUp
                                : StringsSv.signIn,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _mode = isSignUp || isReset
                                    ? _AuthMode.signIn
                                    : _AuthMode.signUp;
                                _message = null;
                              }),
                      child: Text(
                        isSignUp || isReset
                            ? StringsSv.haveAccount
                            : StringsSv.needAccount,
                      ),
                    ),
                    if (!isReset)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _mode = _AuthMode.reset;
                                  _message = null;
                                }),
                        child: const Text(StringsSv.forgotPassword),
                      ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
