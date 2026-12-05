import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/shared_widgets.dart';

/// Authentication screen supporting live Sign In, Sign Up, and Password Reset.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.controller});

  final UniScoutController controller;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

enum _AuthView { signIn, signUp, resetPassword }

class _AuthScreenState extends State<AuthScreen> {
  _AuthView _view = _AuthView.signIn;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  int _academicYear = 1;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _fullNameCtrl = TextEditingController();
  final _matricCtrl = TextEditingController();
  final _facultyCtrl = TextEditingController(
    text: 'Faculty of Informatics and Computing',
  );
  final _programCtrl = TextEditingController(
    text: 'Bachelor of Computer Science (Software Development)',
  );
  final _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _fullNameCtrl.dispose();
    _matricCtrl.dispose();
    _facultyCtrl.dispose();
    _programCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _switchView(_AuthView next) {
    setState(() {
      _view = next;
      _passwordCtrl.clear();
      _confirmPasswordCtrl.clear();
    });
  }

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    try {
      if (_view == _AuthView.signUp) {
        if (email.isEmpty ||
            _fullNameCtrl.text.trim().isEmpty ||
            _matricCtrl.text.trim().isEmpty ||
            password.isEmpty ||
            _confirmPasswordCtrl.text.isEmpty) {
          throw Exception('Please complete all required fields.');
        }
        if (!email.contains('@')) {
          throw Exception('Please enter a valid email address.');
        }
        if (password.length < 6) {
          throw Exception('Password must be at least 6 characters.');
        }
        if (password != _confirmPasswordCtrl.text) {
          throw Exception('Passwords do not match.');
        }
        await widget.controller.registerAccount(
          email: email,
          password: password,
          fullName: _fullNameCtrl.text.trim(),
          participantCode: _matricCtrl.text.trim(),
          faculty: _facultyCtrl.text.trim(),
          program: _programCtrl.text.trim(),
          academicYear: _academicYear,
          phoneNo: _phoneCtrl.text.trim(),
        );
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Account created and signed in!'),
            backgroundColor: UniScoutColors.success,
          ),
        );
      } else if (_view == _AuthView.signIn) {
        if (email.isEmpty || password.isEmpty) {
          throw Exception('Please enter your email and password.');
        }
        await widget.controller.signIn(email: email, password: password);
      } else if (_view == _AuthView.resetPassword) {
        if (email.isEmpty || password.isEmpty || _confirmPasswordCtrl.text.isEmpty) {
          throw Exception('Please enter your email and new password.');
        }
        if (password.length < 6) {
          throw Exception('New password must be at least 6 characters.');
        }
        if (password != _confirmPasswordCtrl.text) {
          throw Exception('Passwords do not match.');
        }
        final res = await widget.controller.resetPassword(
          email: email,
          newPassword: password,
        );
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] as String?) ?? 'Password reset successfully.',
            ),
            backgroundColor: UniScoutColors.success,
          ),
        );
        _switchView(_AuthView.signIn);
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: UniScoutColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      backgroundColor: UniScoutColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_view != _AuthView.signIn)
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => _switchView(_AuthView.signIn),
                        )
                      else
                        ActionChip(
                          avatar: Icon(
                            c.isConnected
                                ? Icons.check_circle
                                : Icons.cloud_off,
                            size: 16,
                            color: c.isConnected
                                ? UniScoutColors.success
                                : UniScoutColors.danger,
                          ),
                          label: Text(
                            c.isConnected ? 'Server Online' : 'Server Offline',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: c.isLoading ? null : c.checkServerHealth,
                        ),
                      TextButton.icon(
                        onPressed: () => showDbSettingsDialog(context, c),
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Server Settings'),
                      ),
                    ],
                  ),
                  if (!c.isConnected && c.lastError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: UniScoutColors.danger.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: UniScoutColors.danger.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 18,
                            color: UniScoutColors.danger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              c.lastError!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: UniScoutColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (_view == _AuthView.signIn) ...[
                    const Icon(
                      Icons.school_rounded,
                      size: 48,
                      color: UniScoutColors.primary,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'UniScout',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: UniScoutColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'UniSZA Campus Event & Opportunity Platform',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: UniScoutColors.muted,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: UniScoutColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          switch (_view) {
                            _AuthView.signIn => 'Sign in',
                            _AuthView.signUp => 'Create Account',
                            _AuthView.resetPassword => 'Reset Password',
                          },
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (_view == _AuthView.resetPassword) ...[
                          const SizedBox(height: 6),
                          const Text(
                            'Enter your registered UniScout email and choose a new password.',
                            style: TextStyle(
                              fontSize: 13,
                              color: UniScoutColors.muted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (_view == _AuthView.signUp) ...[
                          TextField(
                            controller: _fullNameCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Full Name *',
                              hintText: 'e.g. Muhammad Adam Haris',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _matricCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Matric Number *',
                              hintText: 'e.g. 083370',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _facultyCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Faculty',
                              prefixIcon: Icon(Icons.account_balance_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _programCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Program',
                              prefixIcon: Icon(Icons.menu_book_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: LabeledDropdown<int>(
                                  label: 'Year',
                                  value: _academicYear,
                                  items: [1, 2, 3, 4]
                                      .map(
                                        (y) => DropdownMenuItem(
                                          value: y,
                                          child: Text('Year $y'),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) => setState(
                                    () => _academicYear = v ?? _academicYear,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _phoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Phone Number',
                                    hintText: '012-3456789',
                                    prefixIcon: Icon(Icons.phone_outlined),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email Address *',
                            hintText: 'student@putra.unisza.edu.my',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          textInputAction: _view == _AuthView.signIn
                              ? TextInputAction.done
                              : TextInputAction.next,
                          onSubmitted: _view == _AuthView.signIn
                              ? (_) => _submit()
                              : null,
                          decoration: InputDecoration(
                            labelText: _view == _AuthView.resetPassword
                                ? 'New Password *'
                                : 'Password *',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                        ),
                        if (_view != _AuthView.signIn) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _confirmPasswordCtrl,
                            obscureText: _obscureConfirm,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: _view == _AuthView.resetPassword
                                  ? 'Confirm New Password *'
                                  : 'Confirm Password *',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (_view == _AuthView.signIn) ...[
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () =>
                                  _switchView(_AuthView.resetPassword),
                              child: const Text(
                                'Forgot Password?',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ] else
                          const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: c.isLoading ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: UniScoutColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: c.isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.arrow_forward, size: 18),
                          label: Text(
                            switch (_view) {
                              _AuthView.signIn => 'SIGN IN',
                              _AuthView.signUp => 'CREATE ACCOUNT',
                              _AuthView.resetPassword => 'UPDATE PASSWORD',
                            },
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (_view != _AuthView.resetPassword) ...[
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () => _switchView(
                              _view == _AuthView.signUp
                                  ? _AuthView.signIn
                                  : _AuthView.signUp,
                            ),
                            child: Text(
                              _view == _AuthView.signUp
                                  ? 'Already have an account? Sign in'
                                  : "Don't have an account? Sign up",
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
