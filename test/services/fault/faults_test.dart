import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/services/fault/faults.dart';

void main() {
  group('FaultExtension.message for ExceptionFault', () {
    test('returns trimmed PlatformException message when non-empty', () {
      final fault = Fault<void>.fromObjectAndStackTrace(
        PlatformException(
          code: 'sign_in_failed',
          message: 'com.google.android.gms.common.api.ApiException: 10: ',
        ),
        StackTrace.current,
      );

      expect(
        fault.message,
        'com.google.android.gms.common.api.ApiException: 10:',
      );
    });

    test('falls back to PlatformException code when message is null', () {
      final fault = Fault<void>.fromObjectAndStackTrace(
        PlatformException(code: 'sign_in_failed'),
        StackTrace.current,
      );

      expect(fault.message, 'sign_in_failed');
    });

    test('extracts message from generic Exception via splitError', () {
      final fault = Fault<void>.fromObjectAndStackTrace(
        Exception('Something failed'),
        StackTrace.current,
      );

      expect(fault.message, 'Something failed');
    });
  });

  group('Fault.fromObjectAndStackTrace passthrough', () {
    test('returns identical Fault<dynamic> instance without re-wrapping', () {
      final originalTrace = StackTrace.fromString('original-stack');
      final original = FirebaseFault<dynamic>(
        'Permission denied.',
        originalTrace,
      );

      final result = Fault.fromObjectAndStackTrace(
        original,
        StackTrace.fromString('new-stack'),
      );

      expect(result, same(original));
      expect(result, isA<FirebaseFault<dynamic>>());
      expect(result.message, 'Permission denied.');
      expect(result.stackTrace, same(originalTrace));
    });

    test('preserves FirebaseFault subtype and stackTrace when re-typing', () {
      final originalTrace = StackTrace.fromString('original-stack');
      final original = FirebaseFault<dynamic>(
        'Permission denied.',
        originalTrace,
      );

      final result = Fault<void>.fromObjectAndStackTrace(
        original,
        StackTrace.fromString('new-stack'),
      );

      expect(result, isA<FirebaseFault<void>>());
      expect(result.message, 'Permission denied.');
      expect(result.stackTrace, same(originalTrace));
    });
  });
}
