import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Resolves the API base URL for the current platform.
///
/// On the Android emulator the host machine is reachable at 10.0.2.2;
/// everywhere else localhost works.
String resolveApiBaseUrl() {
  if (kIsWeb) return _webUrl;
  if (Platform.isAndroid && const bool.fromEnvironment('DEBUG')) {
    return 'http://10.0.2.2:8000/api/v1';
  }
  return 'http://localhost:8000/api/v1';
}

const String _webUrl = 'http://localhost:8000/api/v1';
