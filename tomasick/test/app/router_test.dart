import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/main.dart';

class _MockScanRepository extends Mock implements ScanRepository {}

void main() {
  // TC-01 / FR-01 / FR-23 / NFR-06
  group('TC-01 Shell navigation & initial route', () {
    testWidgets(
      'starts on /scan when onboarding_done=true and switches across all 3 tabs',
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
              scanScreenBuilderProvider.overrideWithValue(
                (_) => const Center(child: Text('Fake Scan Screen')),
              ),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        final ProviderContainer container = tester.container();
        expect(container.read(activeNavBranchProvider), 1);
        expect(find.text('Fake Scan Screen'), findsOneWidget);
        expect(find.text('Riwayat'), findsOneWidget);
        expect(find.text('Ensiklopedia'), findsOneWidget);
        expect(find.byTooltip('Scan'), findsOneWidget);

        // Switch to Riwayat tab (branch 0).
        await tester.tap(find.text('Riwayat'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), 0);
        expect(find.text('Riwayat scan'), findsOneWidget);
        expect(find.text('Belum ada riwayat scan'), findsOneWidget);

        // Switch to Ensiklopedia tab (branch 2).
        await tester.tap(find.text('Ensiklopedia'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), 2);
        expect(find.text('Ensiklopedia penyakit'), findsOneWidget);
        expect(find.text('Bercak kering'), findsOneWidget);
        expect(find.text('Early blight'), findsOneWidget);
        expect(find.text('Sehat'), findsWidgets);

        // Switch back to Scan tab via center FAB (branch 1).
        await tester.tap(find.byTooltip('Scan'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), 1);
        expect(find.text('Fake Scan Screen'), findsOneWidget);
      },
    );
  });
}
