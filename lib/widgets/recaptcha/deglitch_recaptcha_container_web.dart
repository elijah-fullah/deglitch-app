import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';

const String deglitchRecaptchaContainerId =
    'deglitch-phone-recaptcha-container';
const String _viewType = 'deglitch-phone-recaptcha-view';
bool _viewFactoryRegistered = false;

void _registerViewFactory() {
  if (_viewFactoryRegistered) return;

  ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
    final element = html.DivElement()..id = deglitchRecaptchaContainerId;
    element.style
      ..width = '100%'
      ..minHeight = '70px'
      ..display = 'flex'
      ..alignItems = 'center'
      ..justifyContent = 'center'
      ..overflow = 'visible'
      ..backgroundColor = 'transparent';
    return element;
  });

  _viewFactoryRegistered = true;
}

/// Hosts Firebase's compact inline reCAPTCHA inside the DēGlitch OTP card.
/// Google supplies and validates the actual checkbox and challenge.
class DgWebRecaptchaContainer extends StatelessWidget {
  const DgWebRecaptchaContainer({super.key});

  @override
  Widget build(BuildContext context) {
    _registerViewFactory();
    return const SizedBox(
      width: double.infinity,
      height: 76,
      child: HtmlElementView(viewType: _viewType),
    );
  }
}
