import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pnestaffapp/core/di/injection.dart';
import 'package:pnestaffapp/core/error/crash_reporting_service.dart';
import 'package:pnestaffapp/core/utils/app_logger.dart';

/// Global bloc diagnostics. Uncaught bloc errors are logged centrally and sent
/// to Crashlytics as non-fatal reports.
class AppBlocObserver extends BlocObserver {
  const new();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    getIt<AppLogger>().e(
      '${bloc.runtimeType} error',
      error: error,
      stackTrace: stackTrace,
    );
    getIt<CrashReportingService>().recordError(
      error,
      stackTrace,
      reason: '${bloc.runtimeType} error',
    );
    super.onError(bloc, error, stackTrace);
  }
}
