import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/fcm_service.dart';
import '../../core/theme.dart';
import 'auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();

  StreamSubscription<OtpNotificationPayload>? _otpSub;
  StreamSubscription<AuthorizationStatus>? _permSub;
  String? _receivedPushOtp;

  // 0 = phone, 1 = otp, 2 = set name
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _initFcmListeners();
  }

  void _initFcmListeners() {
    final fcm = FcmService();
    _permSub = fcm.permissionStream.listen((_) {
      if (mounted) setState(() {});
    });
    _otpSub = fcm.otpStream.listen((payload) {
      if (!mounted) return;
      _applyReceivedOtpPayload(payload);
    });

    final pending = fcm.consumePendingOtp();
    if (pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyReceivedOtpPayload(pending);
      });
    }
  }

  void _applyReceivedOtpPayload(OtpNotificationPayload payload) {
    setState(() {
      _receivedPushOtp = payload.code;
      if (_phoneController.text.trim().isEmpty &&
          payload.phone != null &&
          payload.phone!.isNotEmpty) {
        _phoneController.text = payload.phone!;
      }
      if (_step == 1 || payload.code.length == 6) {
        _step = 1;
        _otpController.text = payload.code;
      }
    });
    _showInfo('Verification code ${payload.code} received via notification.');
  }

  @override
  void dispose() {
    _otpSub?.cancel();
    _permSub?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  String get _phone => _phoneController.text.trim();

  // ─── Actions ────────────────────────────────────────────────────────────────

  Future<void> _onContinue() async {
    if (_step == 0) await _sendOtp();
    else if (_step == 1) await _verifyOtp();
    else if (_step == 2) await _saveName();
  }

  Future<void> _sendOtp() async {
    final phone = _phone;
    if (phone.length < 9) {
      _showError('Enter a valid phone number (at least 9 digits)');
      return;
    }

    _receivedPushOtp = null;

    // requestOtp returns true  → OTP was sent (new / unregistered user)
    // requestOtp returns false → either direct login happened OR network error
    final otpSent = await ref.read(authProvider.notifier).requestOtp(phone);
    if (!mounted) return;

    final s = ref.read(authProvider);
    if (s.status == AuthStatus.authenticated) return; // direct login — done

    if (s.errorMessage != null) {
      _showError(s.errorMessage!);
      return;
    }

    if (otpSent) {
      final pending = FcmService().consumePendingOtp(phone: phone);
      final prefillCode = pending?.code ?? _receivedPushOtp;
      setState(() {
        _step = 1;
        _otpController.text =
            (prefillCode != null && prefillCode.length == 6) ? prefillCode : '';
      });
      _showInfo(
        FcmService().isFirebaseReady
            ? 'OTP sent — check your push notification (or server console).'
            : 'OTP sent — check the server console for the code.',
      );
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      _showError('Enter the 6-digit OTP');
      return;
    }

    final ok = await ref.read(authProvider.notifier).verifyOtp(_phone, otp);
    if (!mounted) return;

    if (!ok) {
      _showError(ref.read(authProvider).errorMessage ?? 'Verification failed');
      return;
    }

    // Check if this is a brand-new user who needs to set their name
    if (ref.read(authProvider).isNewUser) {
      setState(() {
        _step = 2;
        _nameController.clear();
      });
    }
    // If not new, main.dart watches AuthStatus.authenticated and navigates automatically.
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      _showError('Enter at least 2 characters for your name');
      return;
    }

    final ok = await ref.read(authProvider.notifier).completeRegistration(name);
    if (!mounted) return;

    if (!ok) {
      _showError(ref.read(authProvider).errorMessage ?? 'Could not save name');
    }
    // On success, AuthStatus becomes authenticated → main.dart navigates away.
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────

  void _showInfo(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        msg,
        style: const TextStyle(
          color: Color(0xFF101820),
          fontWeight: FontWeight.w600,
        ),
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: SimboTheme.successGreen,
    ));
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: SimboTheme.errorRed,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ─── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authProvider).status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: SimboTheme.backgroundDark,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Logo ──────────────────────────────────────────────────────
                Center(
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      width: 150,
                      height: 150,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'YEROO DELIVERY',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: SimboTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 36),

                // ── Card ──────────────────────────────────────────────────────
                Container(
                  decoration: BoxDecoration(
                    color: SimboTheme.surfaceDark,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                  ),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Step dots
                      _StepDots(step: _step),
                      const SizedBox(height: 24),

                      // Step 0 — phone
                      if (_step == 0) ...[
                        _label('Phone Number'),
                        const SizedBox(height: 8),
                        _PhoneField(controller: _phoneController, enabled: !isLoading),
                        if (FcmService().isFirebaseReady &&
                            FcmService().permissionStatus ==
                                AuthorizationStatus.denied) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: SimboTheme.primaryOrange
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.notifications_off_outlined,
                                  color: SimboTheme.primaryOrange,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Enable notifications to receive your OTP code automatically.',
                                    style: TextStyle(
                                      color: SimboTheme.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await FcmService().requestPermissions();
                                    if (mounted) setState(() {});
                                  },
                                  child: const Text(
                                    'Allow',
                                    style: TextStyle(
                                      color: SimboTheme.primaryOrange,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],

                      // Step 1 — OTP
                      if (_step == 1) ...[
                        _label('Phone Number'),
                        const SizedBox(height: 8),
                        _PhoneField(controller: _phoneController, enabled: false),
                        const SizedBox(height: 16),
                        _label('OTP Code'),
                        const SizedBox(height: 8),
                        _OtpField(controller: _otpController, enabled: !isLoading),
                      ],

                      // Step 2 — name
                      if (_step == 2) ...[
                        _label('Your Name'),
                        const SizedBox(height: 8),
                        _NameField(controller: _nameController, enabled: !isLoading),
                      ],

                      const SizedBox(height: 24),

                      // Primary button
                      isLoading
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 6),
                                child: CircularProgressIndicator(
                                  color: SimboTheme.primaryOrange,
                                  strokeWidth: 2.5,
                                ),
                              ),
                            )
                          : ElevatedButton(
                              onPressed: _onContinue,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SimboTheme.primaryOrange,
                                foregroundColor: SimboTheme.backgroundDark,
                                padding: const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                _buttonLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),

                      // Back / Resend row
                      if (_step == 1 && !isLoading) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: () => setState(() {
                                _step = 0;
                                _otpController.clear();
                              }),
                              child: const Text(
                                '← Change number',
                                style: TextStyle(
                                  color: SimboTheme.primaryOrange,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _sendOtp,
                              child: const Text(
                                'Resend OTP',
                                style: TextStyle(
                                  color: SimboTheme.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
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
    );
  }

  String get _subtitle {
    if (_step == 0) return 'Enter your phone number to get started';
    if (_step == 1) return 'Check the server console for your OTP';
    return 'Almost there! What should we call you?';
  }

  String get _buttonLabel {
    if (_step == 0) return 'Send OTP';
    if (_step == 1) return 'Verify OTP';
    return 'Start Ordering →';
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          color: SimboTheme.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      );
}

// ─── Step dots ────────────────────────────────────────────────────────────────

class _StepDots extends StatelessWidget {
  final int step;
  const _StepDots({required this.step});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final isActive = i == step;
        final isPast   = i < step;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 6,
          width: isActive ? 20 : 6,
          decoration: BoxDecoration(
            color: isActive
                ? SimboTheme.primaryOrange
                : isPast
                    ? SimboTheme.primaryOrange.withValues(alpha: 0.4)
                    : Colors.white12,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

// ─── Reusable field widgets ───────────────────────────────────────────────────

class _PhoneField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  const _PhoneField({required this.controller, required this.enabled});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      style: TextStyle(
        color: enabled ? Colors.white : Colors.white54,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: '09XXXXXXXX',
        prefixIcon: const Icon(Icons.phone_outlined, size: 20),
        filled: !enabled,
        fillColor: Colors.white.withValues(alpha: 0.04),
      ),
    );
  }
}

class _OtpField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  const _OtpField({required this.controller, required this.enabled});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      maxLength: 6,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 28,
        fontWeight: FontWeight.bold,
        letterSpacing: 10,
      ),
      decoration: const InputDecoration(
        hintText: '------',
        counterText: '',
        prefixIcon: Icon(Icons.lock_outline, size: 20),
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  const _NameField({required this.controller, required this.enabled});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.name,
      textCapitalization: TextCapitalization.words,
      style: const TextStyle(color: Colors.white, fontSize: 16),
      decoration: const InputDecoration(
        hintText: 'e.g. Abebe Bekele',
        prefixIcon: Icon(Icons.person_outline, size: 20),
      ),
    );
  }
}
