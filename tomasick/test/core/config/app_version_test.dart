import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/config/app_version.dart';

void main() {
  group('app_version', () {
    test('defaults to build 12 version 1.1.2', () {
      expect(appVersionMajor, 1);
      expect(defaultAppBuildNumber, 12);
      expect(appVersionName, '1.1.2');
    });

    test('formatBuildVersion formats <major>.<tens>.<ones> accurately', () {
      expect(formatBuildVersion(0), '1.0.0');
      expect(formatBuildVersion(1), '1.0.1');
      expect(formatBuildVersion(9), '1.0.9');
      expect(formatBuildVersion(10), '1.1.0');
      expect(formatBuildVersion(12), '1.1.2');
      expect(formatBuildVersion(13), '1.1.3');
      expect(formatBuildVersion(20), '1.2.0');
      expect(formatBuildVersion(25), '1.2.5');
    });
  });
}
