import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_emblem.dart';

enum _AuthMode { login, register, forgotPassword }

class AuthScreen extends StatefulWidget {
  final AuthService? authService;
  final void Function(UserProfile user) onAuthenticated;

  const AuthScreen({
    super.key,
    this.authService,
    required this.onAuthenticated,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final AuthService _fallbackAuth = AuthService();
  AuthService get _auth => widget.authService ?? _fallbackAuth;

  _AuthMode _mode = _AuthMode.login;
  bool _obscureLoginPassword = true;
  bool _obscureRegPassword = true;
  bool _obscureResetPassword = true;

  final TextEditingController _loginMobileController = TextEditingController();
  final TextEditingController _loginPasswordController = TextEditingController();

  final TextEditingController _regNameController = TextEditingController();
  final TextEditingController _regMobileController = TextEditingController();
  final TextEditingController _regDobController = TextEditingController();
  final TextEditingController _regEmailController = TextEditingController();
  final TextEditingController _regPasswordController = TextEditingController();
  final TextEditingController _regConfirmPasswordController =
      TextEditingController();

  final TextEditingController _resetMobileController = TextEditingController();
  final TextEditingController _otpInputController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmNewPasswordController =
      TextEditingController();
  String? _generatedOtp;
  bool _otpSent = false;

  @override
  void initState() {
    super.initState();
    try {
      if (_auth.getAllUsers().isEmpty) {
        _mode = _AuthMode.register;
      }
    } catch (_) {
      _mode = _AuthMode.register;
    }
  }

  @override
  void dispose() {
    _loginMobileController.dispose();
    _loginPasswordController.dispose();
    _regNameController.dispose();
    _regMobileController.dispose();
    _regDobController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _regConfirmPasswordController.dispose();
    _resetMobileController.dispose();
    _otpInputController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final initial = DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1940),
      lastDate: now,
    );
    if (picked != null) {
      final d = picked.day.toString().padLeft(2, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final y = picked.year.toString();
      _regDobController.text = '$d-$m-$y';
    }
  }

  void _handleLogin() {
    try {
      final user = _auth.loginWithMobile(
        mobileNumber: _loginMobileController.text,
        password: _loginPasswordController.text,
      );
      _showSnack('Welcome back, ${user.fullName}!');
      widget.onAuthenticated(user);
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _handleRegister() {
    final name = _regNameController.text.trim();
    final mobile = _regMobileController.text.trim();
    final dob = _regDobController.text.trim();
    final email = _regEmailController.text.trim();
    final pass = _regPasswordController.text;
    final confirm = _regConfirmPasswordController.text;

    if (name.length < 2) {
      _showSnack('Please enter your full name.');
      return;
    }
    if (_auth.normalizeMobile(mobile).length < 10) {
      _showSnack('Please enter a valid 10-digit mobile number.');
      return;
    }
    if (dob.isEmpty) {
      _showSnack('Please enter or pick your Date of Birth.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      _showSnack('Please enter a valid Email ID.');
      return;
    }
    if (pass.length < 6) {
      _showSnack('Password must be at least 6 characters.');
      return;
    }
    if (pass != confirm) {
      _showSnack('Passwords do not match.');
      return;
    }

    try {
      final user = _auth.registerUser(
        fullName: name,
        mobileNumber: mobile,
        dateOfBirth: dob,
        email: email,
        password: pass,
      );
      _loginMobileController.text = user.mobileNumber;
      _showSnack('Profile created! User ID: ${user.mobileNumber}');
      widget.onAuthenticated(user);
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _handleSendOtp() {
    try {
      final otp = _auth.generateOtpForMobile(_resetMobileController.text);
      setState(() {
        _generatedOtp = otp;
        _otpSent = true;
      });
      _showSnack('OTP sent to registered mobile number: $otp');
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _handleResetPassword() {
    final enteredOtp = _otpInputController.text.trim();
    final newPass = _newPasswordController.text;
    final confirmNew = _confirmNewPasswordController.text;

    if (!_otpSent || _generatedOtp == null) {
      _showSnack('Please send OTP to your registered mobile number first.');
      return;
    }
    if (enteredOtp != _generatedOtp) {
      _showSnack('Invalid OTP. Please check the 6-digit code and try again.');
      return;
    }
    if (newPass.length < 6) {
      _showSnack('New password must be at least 6 characters.');
      return;
    }
    if (newPass != confirmNew) {
      _showSnack('New passwords do not match.');
      return;
    }

    try {
      final mobile = _resetMobileController.text.trim();
      _auth.resetPassword(
        mobileNumber: mobile,
        newPassword: newPass,
      );
      setState(() {
        _loginMobileController.text = _auth.normalizeMobile(mobile);
        _loginPasswordController.clear();
        _otpInputController.clear();
        _newPasswordController.clear();
        _confirmNewPasswordController.clear();
        _generatedOtp = null;
        _otpSent = false;
        _mode = _AuthMode.login;
      });
      _showSnack('Password reset successful! Please login with your new password.');
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Widget _buildModeBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2F7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(child: _modeChip('Login', _AuthMode.login)),
          const SizedBox(width: 4),
          Expanded(child: _modeChip('Create Profile', _AuthMode.register)),
          const SizedBox(width: 4),
          Expanded(child: _modeChip('OTP Reset', _AuthMode.forgotPassword)),
        ],
      ),
    );
  }

  Widget _modeChip(String label, _AuthMode target) {
    final active = _mode == target;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _mode = target),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppTheme.navyPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppTheme.navyDark.withValues(alpha: 0.16),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Welcome Back',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Sign in using your registered Mobile Number (User ID) and Password',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _loginMobileController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Mobile Number / User ID',
            hintText: 'e.g. 9876543210',
            prefixIcon: Icon(Icons.phone_android),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _loginPasswordController,
          obscureText: _obscureLoginPassword,
          onSubmitted: (_) => _handleLogin(),
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureLoginPassword ? Icons.visibility : Icons.visibility_off,
              ),
              onPressed: () => setState(
                () => _obscureLoginPassword = !_obscureLoginPassword,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              setState(() {
                _resetMobileController.text = _loginMobileController.text;
                _otpSent = false;
                _generatedOtp = null;
                _mode = _AuthMode.forgotPassword;
              });
            },
            child: const Text('Forgot Password? Reset via OTP'),
          ),
        ),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: _handleLogin,
          icon: const Icon(Icons.login),
          label: const Text('Login to Workspace'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Create User Profile',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Your mobile number acts as your unique login User ID',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _regNameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Full Name',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regMobileController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Mobile Number (User ID)',
            hintText: '10-digit mobile number',
            prefixIcon: Icon(Icons.phone_android),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regDobController,
          readOnly: true,
          onTap: _pickDob,
          decoration: InputDecoration(
            labelText: 'Date of Birth',
            hintText: 'DD-MM-YYYY',
            prefixIcon: const Icon(Icons.cake_outlined),
            suffixIcon: IconButton(
              icon: const Icon(Icons.calendar_today),
              onPressed: _pickDob,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regEmailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email ID',
            hintText: 'name@example.com',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regPasswordController,
          obscureText: _obscureRegPassword,
          decoration: InputDecoration(
            labelText: 'Create New Password',
            hintText: 'Minimum 6 characters',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureRegPassword ? Icons.visibility : Icons.visibility_off,
              ),
              onPressed: () =>
                  setState(() => _obscureRegPassword = !_obscureRegPassword),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regConfirmPasswordController,
          obscureText: _obscureRegPassword,
          onSubmitted: (_) => _handleRegister(),
          decoration: const InputDecoration(
            labelText: 'Confirm Password',
            prefixIcon: Icon(Icons.lock_reset),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _handleRegister,
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('Create Profile & Continue'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildForgotPasswordForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Recover Password via OTP',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Verify your registered mobile number and set a new password',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _resetMobileController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Registered Mobile Number',
                  prefixIcon: Icon(Icons.phone_android),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _handleSendOtp,
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              ),
              child: const Text(
                'Send OTP',
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ],
        ),
        if (_otpSent && _generatedOtp != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.goldAccent),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_user,
                    color: AppTheme.goldAccent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'OTP sent to mobile: $_generatedOtp',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _otpInputController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Enter 6-Digit OTP',
              prefixIcon: Icon(Icons.sms_outlined),
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _newPasswordController,
            obscureText: _obscureResetPassword,
            decoration: InputDecoration(
              labelText: 'New Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureResetPassword
                      ? Icons.visibility
                      : Icons.visibility_off,
                ),
                onPressed: () => setState(
                  () => _obscureResetPassword = !_obscureResetPassword,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmNewPasswordController,
            obscureText: _obscureResetPassword,
            onSubmitted: (_) => _handleResetPassword(),
            decoration: const InputDecoration(
              labelText: 'Confirm New Password',
              prefixIcon: Icon(Icons.lock_reset),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _handleResetPassword,
            icon: const Icon(Icons.key),
            label: const Text('Verify OTP & Reset Password'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.navyPrimary, AppTheme.navyDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Column(
                      children: [
                        LetsKnowAiIcon(size: 62),
                        SizedBox(height: 12),
                        Text(
                          "Let's Know AI",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Bilingual Indian Legal Assistant • BNS • BNSS • BSA',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildModeBar(),
                        const SizedBox(height: 18),
                        if (_mode == _AuthMode.login) _buildLoginForm(),
                        if (_mode == _AuthMode.register) _buildRegisterForm(),
                        if (_mode == _AuthMode.forgotPassword)
                          _buildForgotPasswordForm(),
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