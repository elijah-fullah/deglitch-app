import 'package:flutter/widgets.dart';

const String deglitchRecaptchaContainerId =
    'deglitch-phone-recaptcha-container';

/// Empty on Android/iOS; Firebase uses native app verification there.
class DgWebRecaptchaContainer extends StatelessWidget {
  const DgWebRecaptchaContainer({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
