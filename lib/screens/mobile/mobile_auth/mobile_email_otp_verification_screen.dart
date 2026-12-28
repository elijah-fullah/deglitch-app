import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../constants/colors/colors.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/email_signup_otp_service.dart';
import 'auth_components.dart';

/// Email OTP registration screen using the existing DēGlitch six-cell OTP UI.
///
/// The code remains a real editable field underneath the six visual cells, so
/// users can type or paste it and supported platforms can offer one-time-code
/// autofill. No inbox-reading permission is used.
class MobileEmailOtpVerificationScreen extends StatefulWidget {
  const MobileEmailOtpVerificationScreen({
    super.key,
    required this.email,
    required this.displayName,
  });

  final String email;
  final String displayName;

  @override
  State<MobileEmailOtpVerificationScreen> createState() =>
      _MobileEmailOtpVerificationScreenState();
}

class _MobileEmailOtpVerificationScreenState
    extends State<MobileEmailOtpVerificationScreen> {
  static const int _codeLength = 6;
  static const int _resendCooldownSeconds = 60;

  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocusNode = FocusNode(debugLabel: 'Email OTP');
  Timer? _countdown;
  int _secondsRemaining = 0;
  bool _sending = false;
  bool _verifying = false;
  bool _sentAtLeastOnce = false;
  bool _completed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _codeController.addListener(_handleCodeChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sendCode();
    });
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _codeController.removeListener(_handleCodeChanged);
    _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  void _focusCodeInput() {
    if (!mounted || _completed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_completed) _codeFocusNode.requestFocus();
    });
  }

  void _handleCodeChanged() {
    if (!mounted) return;
    setState(() => _error = null);

    if (_codeController.text.trim().length == _codeLength &&
        _sentAtLeastOnce &&
        !_sending &&
        !_verifying &&
        !_completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_verifying && !_sending && !_completed) {
          unawaited(_verifyCode());
        }
      });
    }
  }

  void _startCountdown([int seconds = _resendCooldownSeconds]) {
    _countdown?.cancel();
    setState(() => _secondsRemaining = seconds);
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  Future<void> _sendCode({bool resend = false}) async {
    if (_sending || _verifying || _completed) return;

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      await EmailSignupOtpService.instance.sendSignupCode(
        email: widget.email,
        displayName: widget.displayName,
      );
      if (!mounted || _completed) return;

      // Clear an old code only after the backend confirms a successful resend.
      if (resend) _codeController.clear();
      setState(() => _sentAtLeastOnce = true);
      _startCountdown();
      _focusCodeInput();
    } on EmailSignupOtpException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);

      final match = RegExp(r'wait about (\d+) seconds').firstMatch(error.message);
      final seconds = int.tryParse(match?.group(1) ?? '');
      if (seconds != null && seconds > 0) _startCountdown(seconds);
    } catch (error, stackTrace) {
      debugPrint('[EMAIL OTP UI] Send failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _error =
              'We could not send the verification email. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verifyCode() async {
    if (_verifying || _sending || _completed || !_sentAtLeastOnce) return;
    final code = _codeController.text.trim();
    if (code.length != _codeLength || !RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = 'Enter the six-digit code from your email.');
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    try {
      final customToken = await EmailSignupOtpService.instance.verifySignupCode(
        email: widget.email,
        code: code,
      );
      if (!mounted || _completed) return;
      _completed = true;
      _countdown?.cancel();
      Navigator.of(context).pop<String>(customToken);
    } on EmailSignupOtpException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error, stackTrace) {
      debugPrint('[EMAIL OTP UI] Code verification failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _error = 'That code could not be verified. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Widget _buildCodeCells() {
    final code = _codeController.text;
    final activeIndex = code.length.clamp(0, _codeLength - 1);

    return Semantics(
      label: DgUiText.translate(context, 'Six-digit email verification code'),
      child: AutofillGroup(
        child: SizedBox(
          height: 66,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: TextField(
                  controller: _codeController,
                  focusNode: _codeFocusNode,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                    signed: false,
                  ),
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(_codeLength),
                  ],
                  // Keep selection enabled so paste remains available.
                  enableInteractiveSelection: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  showCursor: false,
                  cursorColor: Colors.transparent,
                  style: const TextStyle(
                    color: Colors.transparent,
                    fontSize: 1,
                    height: 1,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    isCollapsed: true,
                    counterText: '',
                  ),
                ),
              ),
              IgnorePointer(
                child: Row(
                  children: List.generate(_codeLength, (index) {
                    final hasDigit = index < code.length;
                    final isActive = index == activeIndex && !_completed;
                    return Expanded(
                      child: Container(
                        height: 62,
                        margin: EdgeInsets.only(
                          left: index == 0 ? 0 : 4,
                          right: index == _codeLength - 1 ? 0 : 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: isActive
                                ? const Color(0xFF0878F9)
                                : const Color(0xFFDCEEFF),
                            width: isActive ? 1.7 : 1.2,
                          ),
                          boxShadow: isActive
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF0878F9)
                                        .withValues(alpha: 0.08),
                                    blurRadius: 9,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : const [],
                        ),
                        alignment: Alignment.center,
                        child: DgText(
                          hasDigit ? code[index] : '',
                          style: const TextStyle(
                            color: Color(0xFF173A67),
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _statusMessage {
    if (_verifying) return 'Verifying your email code…';
    if (_sending) return 'Requesting your verification email…';
    if (!_sentAtLeastOnce) return 'Your verification email has not been sent yet.';
    return 'Check your inbox and spam folder for the DēGlitch email.';
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_verifying,
    child: AuthShell(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthBrandHeader(),
          const Gap(30),
          const Icon(
            Icons.mark_email_read_outlined,
            size: 58,
            color: Color(0xFF0878F9),
          ),
          const Gap(18),
          AuthTitle(
            title: 'Verify your email address',
            subtitle:
                'We sent a six-digit verification code to ${widget.email}. Enter it below to finish creating your DēGlitch account.',
          ),
          const Gap(26),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF4FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const DgText(
              'The code expires after 10 minutes. Never share your verification code with anyone.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF587A9F),
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ),
          const Gap(20),
          _buildCodeCells(),
          const Gap(12),
          if (_sending || _verifying)
            Center(
              child: SpinKitChasingDots(
                color: deepBlue,
                size: 20,
              ),
            )
          else
            DgText(
              _statusMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF7894B1),
                fontSize: 11.5,
                height: 1.35,
              ),
            ),
          if (_error != null) ...[
            const Gap(12),
            DgText(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFD34F62), fontSize: 12),
            ),
          ],
          const Gap(18),
          Center(
            child: TextButton(
              onPressed: _secondsRemaining == 0 && !_sending && !_verifying
                  ? () => _sendCode(resend: _sentAtLeastOnce)
                  : null,
              child: DgText(
                _secondsRemaining == 0
                    ? (_sentAtLeastOnce ? 'Resend code' : 'Send code again')
                    : 'Resend code in ${_secondsRemaining}s',
                style: const TextStyle(
                  color: Color(0xFF0878F9),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const Gap(8),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _verifying
                  ? null
                  : () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 17,
              ),
              label: DgText(
                'Back to sign up',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF31577F),
                disabledForegroundColor: const Color(0xFF9AABC0),
                side: const BorderSide(
                  color: Color(0xFFDCE8F5),
                  width: 1.2,
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
