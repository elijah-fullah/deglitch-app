import 'package:cloud_firestore/cloud_firestore.dart';

/// Retrieves the forecasting API endpoint from Firebase.
///
/// Endpoint changes are managed centrally in Firestore rather than
/// hardcoded in the Flutter application.
class AiEndpointConfigService {
  AiEndpointConfigService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<Uri> loadForecastApiBaseUri() async {
    final document = await _firestore
        .collection('app_config')
        .doc('service_endpoints')
        .get();

    if (!document.exists) {
      throw StateError('Forecasting API configuration has not been published.');
    }

    final data = document.data();

    if (data == null || data['enabled'] != true) {
      throw StateError('The forecasting API is currently disabled.');
    }

    final rawUrl = data['forecast_api_base_url'];

    if (rawUrl is! String || rawUrl.trim().isEmpty) {
      throw StateError(
        'The forecasting API URL is missing from configuration.',
      );
    }

    final uri = Uri.tryParse(rawUrl.trim());

    if (uri == null ||
        !uri.isAbsolute ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        !const {'http', 'https'}.contains(uri.scheme.toLowerCase())) {
      throw StateError('The configured forecasting API URL is invalid.');
    }

    // Permit HTTP only for local development.
    const localHosts = {'localhost', '127.0.0.1', '10.0.2.2'};

    final isLocalDevelopment = localHosts.contains(uri.host.toLowerCase());

    if (uri.scheme.toLowerCase() != 'https' && !isLocalDevelopment) {
      throw StateError('The production forecasting API must use HTTPS.');
    }

    return uri;
  }
}
