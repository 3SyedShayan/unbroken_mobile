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
}
