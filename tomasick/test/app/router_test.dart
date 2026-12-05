import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/nav_branch.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/main.dart';

class _MockScanRepository extends Mock implements ScanRepository {}

void main() {
  // TC-01 / TC-29 / FR-01 / FR-23 / NFR-06
  group('TC-29 Shell navigation & /home initial route', () {
    testWidgets(
      'starts on /home when onboarding_done=true and switches across all 5 branches',
      (WidgetTester tester) async {
        final _MockScanRepository scanRepo = _MockScanRepository();
        when(() => scanRepo.watchScans(classId: any(named: 'classId')))
            .thenAnswer(
              (_) => Stream<List<ScanRecord>>.value(const <ScanRecord>[]),
            );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingDoneProvider.overrideWithValue(true),
              scanRepositoryProvider.overrideWithValue(scanRepo),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, int? highlightScanId) => Center(
                  child: Text(
                    'Fake Home Screen (${highlightScanId ?? 'none'})',
                  ),
                ),
              ),
              scanScreenBuilderProvider.overrideWithValue(
                (_) => const Center(child: Text('Fake Scan Screen')),
              ),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        final ProviderContainer container = tester.container();
        expect(container.read(activeNavBranchProvider), NavBranch.home);
        expect(find.text('Fake Home Screen (none)'), findsOneWidget);
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Riwayat'), findsOneWidget);
        expect(find.text('Ensiklopedia'), findsOneWidget);
        expect(find.text('Tentang'), findsOneWidget);
        expect(find.byTooltip('Scan'), findsOneWidget);

        // Switch to Riwayat tab (NavBranch.history).
        await tester.tap(find.text('Riwayat'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), NavBranch.history);
        expect(find.text('Riwayat scan'), findsOneWidget);
        expect(find.text('Belum ada riwayat scan'), findsOneWidget);

        // Switch to Scan tab via center FAB (NavBranch.scan).
        await tester.tap(find.byTooltip('Scan'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), NavBranch.scan);
        expect(find.text('Fake Scan Screen'), findsOneWidget);

        // Switch to Ensiklopedia tab (NavBranch.encyclopedia).
        await tester.tap(find.text('Ensiklopedia'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), NavBranch.encyclopedia);
        expect(find.text('Ensiklopedia penyakit'), findsOneWidget);
        expect(find.text('Bercak kering'), findsOneWidget);
        expect(find.text('Early blight'), findsOneWidget);
        expect(find.text('Sehat'), findsWidgets);

        // Switch to Tentang tab (NavBranch.about).
        await tester.tap(find.text('Tentang'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), NavBranch.about);
        expect(find.text('Tentang aplikasi'), findsOneWidget);

        // Switch back to Beranda tab (NavBranch.home).
        await tester.tap(find.text('Beranda'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), NavBranch.home);
        expect(find.text('Fake Home Screen (none)'), findsOneWidget);
      },
    );

    testWidgets(
      'renders 5-branch bottom nav at 360dp width and 1.3x textScaler without overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingDoneProvider.overrideWithValue(true),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, _) => const SizedBox.shrink(),
              ),
              scanScreenBuilderProvider.overrideWithValue(
                (_) => const SizedBox.shrink(),
              ),
            ],
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(1.3),
              ),
              child: const TomasickApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Riwayat'), findsOneWidget);
        expect(find.text('Ensiklopedia'), findsOneWidget);
        expect(find.text('Tentang'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
