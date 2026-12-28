/// Small network checks used by Auto-connect. Browsers get a no-op version.
export 'network_state_probe_stub.dart'
    if (dart.library.io) 'network_state_probe_io.dart';
