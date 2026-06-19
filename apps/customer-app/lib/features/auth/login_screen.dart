import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import 'auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpRequested = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String get _phone => _phoneController.text.trim();

  Future<void> _requestOtp() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(authProvider.notifier).requestOtp(_phone);
    if (!mounted) return;

    if (success) {
      setState(() {
        _otpRequested = true;
        _otpController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OTP sent. Check the API console for the code.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: SimboTheme.accentGreen,
        ),
      );
    } else {
      _showAuthError();
    }
  }

  Future<void> _verifyOtp() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(authProvider.notifier)
        .verifyOtp(_phone, _otpController.text.trim());
    if (!mounted) return;

    if (!success) {
      _showAuthError();
    }
  }

  void _showAuthError() {
    final errorMsg =
        ref.read(authProvider).errorMessage ?? 'Authentication failed';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(errorMsg),
        backgroundColor: SimboTheme.errorRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authProvider);
    final isLoading = state.status == AuthStatus.loading;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: SimboTheme.primaryGold.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delivery_dining,
                      size: 64,
                      color: SimboTheme.primaryGold,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'SIMBO DELIVERY',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: SimboTheme.secondaryCharcoal,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  _otpRequested
                      ? 'Enter the OTP sent to the API console'
                      : 'Log in or start automatically with your phone number',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: SimboTheme.textMuted),
                ),
                const SizedBox(height: 40),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _phoneController,
                            enabled: !_otpRequested && !isLoading,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone Number',
                              prefixIcon: Icon(Icons.phone_outlined, size: 20),
                              hintText: '09XXXXXXXX',
                            ),
                            validator: (val) {
                              final digits =
                                  val?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';
                              return digits.length < 9
                                  ? 'Enter a valid phone number'
                                  : null;
                            },
                          ),
                          if (_otpRequested) ...[
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _otpController,
                              enabled: !isLoading,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              decoration: const InputDecoration(
                                labelText: 'OTP Code',
                                counterText: '',
                                prefixIcon: Icon(Icons.lock_outline, size: 20),
                              ),
                              validator: (val) {
                                final digits =
                                    val?.replaceAll(RegExp(r'[^0-9]'), '') ??
                                    '';
                                return digits.length != 6
                                    ? 'Enter the 6 digit OTP'
                                    : null;
                              },
                            ),
                          ],
                          const SizedBox(height: 24),
                          isLoading
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 8.0,
                                    ),
                                    child: CircularProgressIndicator(
                                      color: SimboTheme.primaryGold,
                                    ),
                                  ),
                                )
                              : ElevatedButton(
                                  onPressed: _otpRequested
                                      ? _verifyOtp
                                      : _requestOtp,
                                  child: Text(
                                    _otpRequested ? 'Verify OTP' : 'Send OTP',
                                  ),
                                ),
                          if (_otpRequested) ...[
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      setState(() => _otpRequested = false);
                                    },
                              child: const Text('Change phone number'),
                            ),
                            TextButton(
                              onPressed: isLoading ? null : _requestOtp,
                              child: const Text('Resend OTP'),
                            ),
                          ],
                        ],
                      ),
                    ),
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
