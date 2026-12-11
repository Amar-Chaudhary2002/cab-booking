import 'dart:developer' as developer;
import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_bloc_observer.dart';
import 'app/di/injection.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    developer.log(
      'Flutter error',
      name: 'Ryvo',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    developer.log(
      'Uncaught error',
      name: 'Ryvo',
      error: error,
      stackTrace: stackTrace,
    );
    return true;
  };

  await configureDependencies(config: AppConfig.fromEnvironment());
  Bloc.observer = const AppBlocObserver();

  runApp(const RyvoApp());
}
