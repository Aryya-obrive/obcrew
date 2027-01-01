import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/core/widgets/force_update_gate.dart';
import 'package:obcrew_app/data/services/force_update_service.dart';

void main() {
  group('ForceUpdateService version & Play Store resolution', () {
    test('locks when current build number is below min_supported_version_code', () {
      expect(
        ForceUpdateService.isVersionOutdated(
          currentVersion: '1.2.11',
          currentBuildNumber: 17,
          minVersion: '',
          minVersionCode: 18,
        ),
        isTrue,
      );
      expect(
        ForceUpdateService.isVersionOutdated(
          currentVersion: '1.2.11',
          currentBuildNumber: 17,
          minVersion: '',
          minVersionCode: 17,
        ),
        isFalse,
      );
    });

    test('locks when current semantic version is below min_supported_version', () {
      expect(
        ForceUpdateService.isVersionOutdated(
          currentVersion: '1.2.10',
          currentBuildNumber: 16,
          minVersion: '1.2.11',
          minVersionCode: 0,
        ),
        isTrue,
      );
      expect(
        ForceUpdateService.isVersionOutdated(
          currentVersion: '1.3.0',
          currentBuildNumber: 18,
          minVersion: '1.2.11',
          minVersionCode: 0,
        ),
        isFalse,
      );
    });

    test('resolvePlayStoreUrl falls back to obcrew.app when shared Remote Config points to obpark.app', () {
      expect(
        ForceUpdateService.resolvePlayStoreUrl(
          'https://play.google.com/store/apps/details?id=obpark.app',
        ),
        'https://play.google.com/store/apps/details?id=obcrew.app',
      );
      expect(
        ForceUpdateService.resolvePlayStoreUrl(''),
        'https://play.google.com/store/apps/details?id=obcrew.app',
      );
      expect(
        ForceUpdateService.resolvePlayStoreUrl(
          'https://play.google.com/store/apps/details?id=obcrew.app',
        ),
        'https://play.google.com/store/apps/details?id=obcrew.app',
      );
    });
  });

  group('ForceUpdateGate widget tests', () {
    testWidgets('shows child normally when app is up to date', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ForceUpdateGate(
            checkUpdateOverride: () async => ForceUpdateStatus.upToDate,
            child: const Scaffold(body: Text('OBCREW Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('OBCREW Home'), findsOneWidget);
      expect(find.byType(ForceUpdateLockScreen), findsNothing);
    });

    testWidgets('locks app with non-dismissible ForceUpdateLockScreen when update is required', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ForceUpdateGate(
            checkUpdateOverride: () async => const ForceUpdateStatus(
              isUpdateRequired: true,
              title: 'Update Required',
              message: 'Please update OBCREW to continue.',
              playStoreUrl:
                  'https://play.google.com/store/apps/details?id=obcrew.app',
              currentVersion: '1.2.10',
              currentBuildNumber: 16,
              minVersion: '1.2.11',
              minVersionCode: 17,
            ),
            child: const Scaffold(body: Text('OBCREW Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ForceUpdateLockScreen), findsOneWidget);
      expect(find.text('Update Required'), findsOneWidget);
      expect(find.text('Please update OBCREW to continue.'), findsOneWidget);
      expect(find.text('Current: v1.2.10 (16)'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);
    });
  });
}
