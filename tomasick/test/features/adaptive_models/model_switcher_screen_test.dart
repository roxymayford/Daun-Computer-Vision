import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/adaptive_models/data/adaptive_models_providers.dart';
import 'package:tomasick/features/adaptive_models/domain/adaptive_model_repository.dart';
import 'package:tomasick/features/adaptive_models/domain/model_descriptor.dart';
import 'package:tomasick/features/adaptive_models/domain/prototype_bank.dart';
import 'package:tomasick/features/adaptive_models/domain/prototype_entry.dart';
import 'package:tomasick/features/adaptive_models/presentation/model_switcher_screen.dart';
import 'package:tomasick/features/adaptive_models/presentation/prototype_bank_screen.dart';

class _FakeModelCatalogRepo implements ModelCatalogRepository {
  _FakeModelCatalogRepo({this.switchCompleter});

  final Completer<void>? switchCompleter;

  ModelCatalogState _state = const ModelCatalogState(
    activeModelId: 'yolo26n-e4',
    models: <ModelDescriptor>[
      ModelDescriptor(
        modelId: 'yolo26n-e4',
        name: 'YOLO26n (Bawaan Cepat)',
        version: '1.0.0',
        runtime: 'litert',
        inputSize: 640,
        supportsCustomClasses: false,
        baseClasses: <String>['healthy', 'early_blight'],
        installed: true,
      ),
      ModelDescriptor(
        modelId: 'ghostnet100-e6',
        name: 'GhostNet-1.0 Adaptif (KD)',
        version: '1.0.0',
        runtime: 'litert',
        inputSize: 640,
        supportsCustomClasses: true,
        baseClasses: <String>['healthy'],
        installed: true,
      ),
    ],
  );

  @override
  Future<Result<ModelCatalogState, Failure>> loadCatalog() async =>
      Success<ModelCatalogState, Failure>(_state);

  @override
  Future<Result<ModelCatalogState, Failure>> switchActiveModel(
    String modelId,
  ) async {
    if (switchCompleter != null) {
      await switchCompleter!.future;
    }
    _state = ModelCatalogState(activeModelId: modelId, models: _state.models);
    return Success<ModelCatalogState, Failure>(_state);
  }

  @override
  Future<Result<ModelCatalogState, Failure>> importModelZip(
    Uint8List zipBytes, {
    ModelTrialRunner? trialRunner,
  }) async => Success<ModelCatalogState, Failure>(_state);

  @override
  Future<Result<ModelCatalogState, Failure>> downloadModelFromUrl(
    Uri url, {
    ModelTrialRunner? trialRunner,
  }) async => Success<ModelCatalogState, Failure>(_state);
}

class _FakePrototypeBankRepo implements PrototypeBankRepository {
  _FakePrototypeBankRepo([PrototypeBank? initial])
    : _bank =
          initial ??
          const PrototypeBank(modelId: 'ghostnet100-e6', modelVersion: '1.0.0');

  PrototypeBank _bank;
  final Map<String, Uint8List> _crops = <String, Uint8List>{};

  @override
  Future<Result<PrototypeBank, Failure>> loadBank({
    required String defaultModelId,
    required String defaultModelVersion,
  }) async => Success<PrototypeBank, Failure>(_bank);

  @override
  Future<Result<void, Failure>> saveBank(PrototypeBank bank) async {
    _bank = bank;
    return const Success<void, Failure>(null);
  }

  @override
  Future<Result<String, Failure>> saveCropBytes(
    String classId,
    int index,
    Uint8List imageBytes,
  ) async {
    final String path = 'fake://$classId/$index';
    _crops[path] = imageBytes;
    return Success<String, Failure>(path);
  }

  @override
  Future<Result<Uint8List, Failure>> readCropBytes(String imagePath) async {
    final Uint8List? bytes = _crops[imagePath];
    if (bytes == null) {
      return const Err<Uint8List, Failure>(StorageFailure('missing'));
    }
    return Success<Uint8List, Failure>(bytes);
  }

  @override
  Future<Result<String, Failure>> exportBankJson(PrototypeBank bank) async =>
      Success<String, Failure>(jsonEncode(bank.toJson()));

  @override
  Future<Result<PrototypeBank, Failure>> importBankJson(String rawJson) async =>
      Success<PrototypeBank, Failure>(
        PrototypeBank.fromJson(jsonDecode(rawJson) as Map<String, dynamic>),
      );
}

Widget _wrapTestApp({
  required Widget home,
  required ModelCatalogRepository catalogRepo,
  required PrototypeBankRepository bankRepo,
}) {
  return ProviderScope(
    overrides: [
      modelCatalogRepositoryProvider.overrideWithValue(catalogRepo),
      prototypeBankRepositoryProvider.overrideWithValue(bankRepo),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('id'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      home: home,
    ),
  );
}

void main() {
  group('ModelSwitcherScreen & PrototypeBankScreen (Phase 7.4)', () {
    testWidgets(
      'displays YOLO26n notice and keeps old model live while background switch loads',
      (WidgetTester tester) async {
        final Completer<void> completer = Completer<void>();
        final _FakeModelCatalogRepo catalogRepo = _FakeModelCatalogRepo(
          switchCompleter: completer,
        );
        final _FakePrototypeBankRepo bankRepo = _FakePrototypeBankRepo();

        await tester.pumpWidget(
          _wrapTestApp(
            home: const ModelSwitcherScreen(),
            catalogRepo: catalogRepo,
            bankRepo: bankRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('YOLO26n (Bawaan Cepat)'), findsOneWidget);
        expect(find.textContaining('kepala embedding'), findsOneWidget);

        await tester.tap(find.byKey(const Key('switch-to-ghostnet100-e6')));
        await tester.pump();

        expect(
          find.textContaining('Memuat ghostnet100-e6 di latar belakang'),
          findsOneWidget,
        );
        expect(find.byType(LinearProgressIndicator), findsOneWidget);

        completer.complete();
        await tester.pumpAndSettle();

        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(find.textContaining('kepala embedding'), findsNothing);
      },
    );

    testWidgets(
      'PrototypeBankScreen renders empty state, adds class from 3 samples, and shows needs-recapture badge',
      (WidgetTester tester) async {
        final _FakeModelCatalogRepo catalogRepo = _FakeModelCatalogRepo();
        final _FakePrototypeBankRepo bankRepo = _FakePrototypeBankRepo(
          const PrototypeBank(
            modelId: 'ghostnet100-e6',
            modelVersion: '1.0.0',
            entries: <String, PrototypeClassEntry>{
              'tanpa_crop': PrototypeClassEntry(
                classId: 'tanpa_crop',
                displayName: 'Bercak Lama',
                modelId: 'ghostnet100-e6',
                modelVersion: '1.0.0',
                prototype: <double>[1.0, 0.0],
                sampleCount: 4,
                createdAtMs: 1,
                needsRecapture: true,
              ),
            },
          ),
        );

        await tester.pumpWidget(
          _wrapTestApp(
            home: PrototypeBankScreen(
              samplePicker: (ImageSource _) async => <Uint8List>[
                Uint8List.fromList(<int>[1, 2, 3, 4]),
                Uint8List.fromList(<int>[5, 6, 7, 8]),
                Uint8List.fromList(<int>[9, 10, 11, 12]),
              ],
            ),
            catalogRepo: catalogRepo,
            bankRepo: bankRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bercak Lama'), findsOneWidget);
        expect(find.text('Perlu foto ulang'), findsOneWidget);

        await tester.tap(find.byKey(const Key('prototype-add-button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('add-class-name-field')),
          'Bercak Abu',
        );
        await tester.tap(find.byKey(const Key('add-class-pick-gallery')));
        await tester.pumpAndSettle();

        final Finder saveBtn = find.byKey(const Key('add-class-save-button'));
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(find.text('Bercak Abu'), findsOneWidget);
        expect(find.text('3 foto contoh · ghostnet100-e6'), findsOneWidget);
      },
    );
  });
}
