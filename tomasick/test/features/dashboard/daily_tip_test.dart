import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/features/dashboard/data/asset_tips_repository.dart';
import 'package:tomasick/features/dashboard/domain/daily_tip.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // TC-35 / FR-28
  group('TC-35 DailyTip & AssetTipsRepository', () {
    test(
      'pickDailyTip is stable within the same day and advances next day',
      () {
        const List<DailyTip> tips = <DailyTip>[
          DailyTip(id: 't1', category: TipCategory.photo, text: 'Tip 1'),
          DailyTip(id: 't2', category: TipCategory.care, text: 'Tip 2'),
          DailyTip(id: 't3', category: TipCategory.care, text: 'Tip 3'),
        ];

        final DailyTip? morning = pickDailyTip(
          tips,
          DateTime(2026, 12, 5, 7, 0),
        );
        final DailyTip? night = pickDailyTip(
          tips,
          DateTime(2026, 12, 5, 23, 55),
        );
        final DailyTip? nextDay = pickDailyTip(
          tips,
          DateTime(2026, 12, 6, 6, 0),
        );

        expect(morning, isNotNull);
        expect(morning, equals(night));
        expect(nextDay, isNotNull);
        expect(nextDay, isNot(equals(morning)));
        expect(pickDailyTip(const <DailyTip>[], DateTime(2026, 12, 5)), isNull);
      },
    );

    test(
      'bundled assets/data/tips.json parses cleanly with >= 20 valid tips',
      () async {
        final AssetTipsRepository repo = AssetTipsRepository();
        final Result<List<DailyTip>, Failure> res = await repo.getAll();

        expect(res.isSuccess, isTrue);
        final List<DailyTip> tips =
            (res as Success<List<DailyTip>, Failure>).value;
        expect(tips.length, greaterThanOrEqualTo(20));
        expect(
          tips.where((DailyTip t) => t.category == TipCategory.photo),
          isNotEmpty,
        );
        expect(
          tips.where((DailyTip t) => t.category == TipCategory.care),
          isNotEmpty,
        );
        for (final DailyTip tip in tips) {
          expect(tip.text.trim(), isNotEmpty);
          expect(tip.text.contains('—'), isFalse);
          expect(tip.text.contains('–'), isFalse);
        }
      },
    );
  });
}
