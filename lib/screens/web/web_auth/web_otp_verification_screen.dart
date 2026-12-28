import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/dg_ui_text.dart';
import 'web_auth_controls.dart';
import 'web_auth_components.dart';

/// SMS verification step used by email/password registration.
///
/// The six visible cells are presentation only. A single numeric text field
/// receives manual input and platform one-time-code autofill. Android SMS
/// Retriever and Firebase's native verification callback remain enabled.
class WebOtpVerificationScreen extends StatefulWidget {
  const WebOtpVerificationScreen({super.key, required this.phoneNumber});

  final String phoneNumber;

  @override
  State<WebOtpVerificationScreen> createState() =>
      _WebOtpVerificationScreenState();
}

class _WebOtpVerificationScreenState
    extends State<WebOtpVerificationScreen> {
  static const int _codeLength = 6;

  // Enable only for Firebase Console fictional phone numbers. This is ignored
  // in release builds, even if the dart-define is accidentally supplied.
  static const bool _phoneAuthTestMode = bool.fromEnvironment(
    'DEGLITCH_PHONE_AUTH_TEST_MODE',
    defaultValue: false,
  );
  static const String _phoneAuthTestCode = String.fromEnvironment(
    'DEGLITCH_PHONE_AUTH_TEST_CODE',
    defaultValue: '',
  );
  bool get _usePhoneAuthTestMode => kDebugMode && _phoneAuthTestMode;

  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocusNode = FocusNode(debugLabel: 'OTP autofill');
  String? _verificationId;
  ConfirmationResult? _webConfirmationResult;
  int? _resendToken;
  int _secondsRemaining = 60;
  Timer? _countdown;
  bool _sending = true;
  bool _verifying = false;
  bool _completed = false;
  bool _autoRetrievalTimedOut = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _codeController.addListener(_handleCodeChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sendCode();
    });
  }

  void _focusCodeInput() {
    if (!mounted || _completed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_completed) {
        _codeFocusNode.requestFocus();
      }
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

  void _handleCodeChanged() {
    if (!mounted) return;
    setState(() {});

    if (_codeController.text.trim().length == _codeLength &&
        _canVerify &&
        !_verifying &&
        !_completed) {
      // A code supplied by platform one-time-code autofill is verified as soon
      // as Firebase has provided a verification ID.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_verifying && !_completed) {
          unawaited(_verifyTypedCode());
        }
      });
    }
  }

  void _startCountdown() {
    _countdown?.cancel();
    setState(() => _secondsRemaining = 60);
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
    if (_sending && resend) return;
    if (resend) _codeController.clear();
    setState(() {
      _sending = true;
      _error = null;
      _autoRetrievalTimedOut = false;
      if (kIsWeb) _webConfirmationResult = null;
    });

    try {
      // Firebase normally chooses Play Integrity and may fall back to its
      // browser reCAPTCHA. Debug test mode skips app verification only for
      // Firebase Console fictional phone numbers; never enable it for real
      // phone numbers or release builds.
      await FirebaseAuth.instance.setSettings(
        appVerificationDisabledForTesting: _usePhoneAuthTestMode,
      );
      if (_usePhoneAuthTestMode) {
        debugPrint(
          'PHONE OTP: fictional-number test mode is enabled; no real SMS is sent.',
        );
      }

      if (kIsWeb) {
        // Firebase's web phone flow creates and manages its own reCAPTCHA
        // verifier. It returns a ConfirmationResult used to validate the OTP.
        final confirmationResult = await FirebaseAuth.instance
            .signInWithPhoneNumber(widget.phoneNumber);
        if (!mounted || _completed) return;
        setState(() {
          _webConfirmationResult = confirmationResult;
          _sending = false;
          _error = null;
        });
        _startCountdown();
        _focusCodeInput();
        if (_codeController.text.trim().length == _codeLength) {
          unawaited(_verifyTypedCode());
        }
        return;
      }

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: widget.phoneNumber,
        autoRetrievedSmsCodeForTesting:
            _usePhoneAuthTestMode && _phoneAuthTestCode.isNotEmpty
            ? _phoneAuthTestCode
            : null,
        timeout: const Duration(seconds: 60),
        forceResendingToken: resend ? _resendToken : null,
        verificationCompleted: (PhoneAuthCredential credential) {
          if (credential.smsCode != null && mounted) {
            _codeController.text = credential.smsCode!;
          }
          // Android can resolve the SMS credential without user interaction.
          unawaited(_verifyCredential(credential));
        },
        verificationFailed: (FirebaseAuthException exception) {
          debugPrint(
            '[PHONE OTP] verificationFailed: '
            'code=${exception.code}, '
            'message=${exception.message}',
          );

          if (!mounted || _completed) return;

          setState(() {
            _sending = false;
            _error = _phoneError(exception);
          });
        },
        codeSent: (String verificationId, int? resendToken) {
          debugPrint(
            '[PHONE OTP] codeSent: Firebase accepted the SMS request.',
          );
          if (!mounted || _completed) return;
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _sending = false;
            _autoRetrievalTimedOut = false;
            _error = null;
          });
          _startCountdown();
          _focusCodeInput();
          if (_codeController.text.trim().length == _codeLength) {
            unawaited(_verifyTypedCode());
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (!mounted || _completed) return;
          setState(() {
            _verificationId = verificationId;
            _sending = false;
            _autoRetrievalTimedOut = true;
          });
          if (_codeController.text.trim().length == _codeLength) {
            unawaited(_verifyTypedCode());
          }
          debugPrint(
            '[PHONE OTP] codeAutoRetrievalTimeout: '
            'Automatic SMS detection expired.',
          );
        },
      );
    } on FirebaseAuthException catch (exception) {
      debugPrint(
        '[PHONE OTP] verificationFailed: '
        'code=${exception.code}, '
        'message=${exception.message}',
      );
      if (mounted && !_completed) {
        setState(() {
          _sending = false;
          _error = _phoneError(exception);
        });
      }
    } catch (_) {
      if (mounted && !_completed) {
        setState(() {
          _sending = false;
          _error =
              'We could not send the verification code. Check your connection and try again.';
        });
      }
    }
  }

  String _phoneError(FirebaseAuthException exception) {
    switch (exception.code) {
      case 'invalid-phone-number':
        return 'That phone number is invalid. Use international format, for example +232…';
      case 'too-many-requests':
        return 'Firebase has temporarily throttled this phone number or network. '
            'Pause testing and use a Firebase fictional test number for repeated checks.';
      case 'quota-exceeded':
        return 'Firebase SMS quota has been reached. Check the project billing plan '
            'and Authentication SMS usage, or use a Firebase fictional test number.';
      case 'operation-not-allowed':
        return 'Phone verification is not enabled for this Firebase project yet.';
      case 'missing-client-identifier':
        return 'Firebase could not verify this Android app for phone OTP. Check that the app package name matches Firebase, add the current signing certificate SHA-1 and SHA-256 fingerprints, and allow the project Firebase Auth domain in the Identity Toolkit API key restrictions.';
      case 'app-not-authorized':
        return 'This Android app is not authorized for Firebase phone verification. Check the registered package name and signing certificate fingerprints in Firebase Project Settings.';
      case 'captcha-check-failed':
        return 'Firebase could not complete its app-verification challenge. '
            'The Android SDK may open a browser fallback when Play Integrity is unavailable. '
            'Check Chrome, app signing fingerprints and the Firebase Auth API key restrictions.';
      case 'network-request-failed':
        return 'Firebase could not reach its verification service. Check the internet connection, '
            'VPN/proxy settings, and access to Google authentication domains.';
      default:
        return exception.message ??
            'Phone verification failed. Please try again.';
    }
  }

  bool get _canVerify =>
      kIsWeb ? _webConfirmationResult != null : _verificationId != null;

  Future<void> _verifyTypedCode() async {
    if (_verifying || _completed) return;
    final code = _codeController.text.trim();
    if (code.length != _codeLength || !_canVerify) return;

    setState(() => _error = null);

    if (kIsWeb) {
      final confirmationResult = _webConfirmationResult;
      if (confirmationResult == null) return;
      await _verifyWebCode(confirmationResult, code);
      return;
    }

    final verificationId = _verificationId;
    if (verificationId == null) return;
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: code,
      );
      await _verifyCredential(credential);
    } on FirebaseAuthException catch (exception) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = _phoneError(exception);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = 'That code could not be verified. Please try again.';
      });
    }
  }

  Future<void> _verifyWebCode(
    ConfirmationResult confirmationResult,
    String code,
  ) async {
    if (!mounted || _completed || _verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final result = await confirmationResult.confirm(code);
      _finishVerification(result);
    } on FirebaseAuthException catch (exception) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = _phoneError(exception);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = 'That code could not be verified. Please try again.';
      });
    }
  }

  Future<void> _verifyCredential(PhoneAuthCredential credential) async {
    if (!mounted || _completed || _verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final result = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
      _finishVerification(result);
    } on FirebaseAuthException catch (exception) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = _phoneError(exception);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = 'That code could not be verified. Please try again.';
      });
    }
  }

  void _finishVerification(UserCredential result) {
    if (!mounted) return;
    _completed = true;
    _countdown?.cancel();
    Navigator.of(context).pop<UserCredential>(result);
  }

  Widget _buildCodeCells() {
    final code = _codeController.text;
    final activeIndex = code.length.clamp(0, _codeLength - 1);

    return Semantics(
      label: DgUiText.translate(context, 'Six-digit verification code'),
      child: AutofillGroup(
        child: SizedBox(
          height: 66,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Keep a real editable field underneath the six visual cells.
              // It is transparent, not disabled or read-only, so the system
              // numeric keyboard and platform one-time-code autofill can use it.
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
                  enableInteractiveSelection: false,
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
                                    color: const Color(
                                      0xFF0878F9,
                                    ).withValues(alpha: 0.08),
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
    if (_verifying) return 'Verifying your code…';
    if (_sending) return 'Requesting your verification code…';
    if (_usePhoneAuthTestMode) {
      return 'TEST MODE: Enter the fixed code configured in Firebase. No SMS is sent.';
    }
    if (_autoRetrievalTimedOut) {
      return 'Automatic SMS detection timed out. You can still enter the six-digit code manually if the message arrives.';
    }
    return 'Check your SMS messages. Enter the six-digit code if it does not fill automatically.';
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_verifying,
    child: WebAuthShell(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WebAuthBrandHeader(),
          const Gap(30),
          const Icon(Icons.sms_outlined, size: 58, color: Color(0xFF0878F9)),
          const Gap(18),
          AuthTitle(
            title: 'Verify your phone number',
            subtitle:
                'We requested a six-digit SMS code for ${widget.phoneNumber}. Enter it below when it arrives. On supported devices, verification may complete automatically.',
          ),
          const Gap(26),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF4FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const DgText(
              'Your phone number is processed by Firebase/Google for SMS verification and abuse prevention.',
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
                  ? () => _sendCode(resend: true)
                  : null,
              child: DgText(
                _secondsRemaining == 0
                    ? 'Resend code'
                    : 'Resend code in ${_secondsRemaining}s',
                style: const TextStyle(
                  color: Color(0xFF0878F9),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
