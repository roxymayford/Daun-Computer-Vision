import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/main.dart';

void main() {
  // T1.4 / FR-01 / NFR-06: Smoke test verifying app boots with Indonesian l10n.
  testWidgets('TomasickApp boots to 3-tab shell cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingDoneProvider.overrideWithValue(true),
          scanScreenBuilderProvider.overrideWithValue(
            (_) => const SizedBox(key: Key('fake_scan_screen')),
          ),
        ],
        child: const TomasickApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('fake_scan_screen')), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Ensiklopedia'), findsOneWidget);
  });
}
