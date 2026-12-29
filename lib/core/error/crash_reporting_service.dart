import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:pnestaffapp/core/config/flavor.dart';

/// Single entry point for crash reporting (Firebase Crashlytics).
///
/// It stays a no-op until [enable] is called, which bootstrap does only after
/// Firebase initialised successfully. Collection is on only when the flavor
/// asks for it ([FlavorConfig.enableCrashReporting]) and the build is not a
/// debug build, so local development never pollutes the dashboard.
///
/// Nothing here may throw: a failing reporter must never turn a handled error
/// into a crash.
@lazySingleton
class CrashReportingService {
  new(this._config);

  final FlavorConfig _config;
  bool _active = false;

  /// Whether reports are actually being sent.
  bool get isActive => _active;

  /// Turns reporting on (or explicitly off) once Firebase is ready.
  Future<void> enable() async {
    final wanted = _config.enableCrashReporting && !kDebugMode;
    try {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        wanted,
      );
      if (wanted) {
        await FirebaseCrashlytics.instance.setCustomKey(
          'flavor',
          _config.flavor.name,
        );
      }
      _active = wanted;
    } on Object {
      _active = false;
    }
  }

  /// Framework errors (build/layout/paint). Reported as fatal, because an
  /// uncaught framework error leaves the UI in an undefined state.
  void recordFlutterError(FlutterErrorDetails details) {
    if (!_active) return;
    _guard(() => FirebaseCrashlytics.instance.recordFlutterFatalError(details));
  }

  /// Any other error. Uncaught ones are fatal; caught-but-unexpected ones are
  /// non-fatal so they still show up without inflating the crash-free rate.
  void recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
    String? reason,
  }) {
    if (!_active) return;
    _guard(
      () => FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        fatal: fatal,
        reason: reason,
      ),
    );
  }

  /// Tags every following report, e.g. the running Shorebird patch, so a
  /// crash can be tied to the exact code that produced it.
  void setKey(String key, Object value) {
    if (!_active) return;
    _guard(() => FirebaseCrashlytics.instance.setCustomKey(key, value));
  }

  void _guard(Future<void> Function() report) {
    try {
      report().ignore();
    } on Object {
      // Reporting is best-effort by design.
    }
  }
}
