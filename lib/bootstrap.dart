import 'dart:async';
import 'dart:developer';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/utils/clock.dart';
import 'core/utils/utils.dart';

/// Bootstraps the application with global error handling and ProviderScope.
Future<void> bootstrap(FutureOr<Widget> Function() builder) async {
  FlutterError.onError = (details) {
    log(details.exceptionAsString(), stackTrace: details.stack);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    log(error.toString(), stackTrace: stack);
    return true;
  };

  runApp(
    ProviderScope(
      overrides: [clockProvider.overrideWithValue(SystemClock())],
      child: await builder(),
    ),
  );
}
