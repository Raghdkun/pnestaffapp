import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pnestaffapp/core/config/flavor.dart';
import 'package:pnestaffapp/core/error/crash_reporting_service.dart';

void main() {
  group('CrashReportingService before enable()', () {
    // Every global error hook calls this service, including errors raised
    // before Firebase exists. It must swallow them without touching Firebase.
    final service = CrashReportingService(FlavorConfig.prod());

    test('is inactive', () {
      expect(service.isActive, isFalse);
    });

    test('record calls are silent no-ops', () {
      expect(() {
        service
          ..recordError(StateError('boom'), StackTrace.current, fatal: true)
          ..recordFlutterError(
            FlutterErrorDetails(exception: StateError('boom')),
          )
          ..setKey('shorebird_patch', 3);
      }, returnsNormally);
      expect(service.isActive, isFalse);
    });
  });
}
