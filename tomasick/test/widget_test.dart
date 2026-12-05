import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/main.dart';

void main() {
  // T1.4 / T6.2 / FR-01 / NFR-06: Smoke test verifying app boots to 5-branch shell cleanly.
  testWidgets('TomasickApp boots to 5-branch shell cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingDoneProvider.overrideWithValue(true),
          dashboardScreenBuilderProvider.overrideWithValue(
            (_, _) => const SizedBox(key: Key('fake_home_screen')),
          ),
          scanScreenBuilderProvider.overrideWithValue(
            (_) => const SizedBox(key: Key('fake_scan_screen')),
          ),
        ],
        child: const TomasickApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('fake_home_screen')), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Ensiklopedia'), findsOneWidget);
    expect(find.text('Tentang'), findsOneWidget);
  });
}
