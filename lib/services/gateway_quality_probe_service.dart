/// Platform-selective public API for gateway quality measurements.
/// Native Android/Windows builds use the dart:io UDP implementation; browser
/// builds receive a no-network stub so dashboard screens remain compilable.
export 'gateway_quality_measurement.dart';
export 'gateway_quality_probe_service_stub.dart'
    if (dart.library.io) 'gateway_quality_probe_service_io.dart';
