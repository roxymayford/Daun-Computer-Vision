import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/adaptive_models_providers.dart';

/// Optional injectable image picker callback for widget tests.
typedef SampleImagePicker = Future<List<Uint8List>> Function(
  ImageSource source,
);

/// Opens the bottom sheet for adding a custom prototype class from 3–10 photos.
Future<bool> showAddCustomClassSheet(
  BuildContext context, {
  SampleImagePicker? samplePicker,
}) async {
  final bool? saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.charcoal,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusSheetTop),
      ),
      side: BorderSide(color: AppColors.sand.withAlpha(0x47)),
    ),
    builder: (BuildContext sheetContext) =>
        AddCustomClassSheet(samplePicker: samplePicker),
  );
  return saved ?? false;
}

/// Modal body guiding zero-backprop prototype registration from 3–10 leaf photos.
class AddCustomClassSheet extends ConsumerStatefulWidget {
  /// Creates an [AddCustomClassSheet].
  const AddCustomClassSheet({super.key, this.samplePicker});

  /// Custom sample picker override used during testing.
  final SampleImagePicker? samplePicker;

  @override
  ConsumerState<AddCustomClassSheet> createState() =>
      _AddCustomClassSheetState();
}

class _AddCustomClassSheetState extends ConsumerState<AddCustomClassSheet> {
  final TextEditingController _nameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final List<_EditableSample> _samples = <_EditableSample>[];

  int _selectedIdx = 0;
  String? _validationError;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickSamples(ImageSource source) async {
    if (_samples.length >= 10) return;
    final List<Uint8List> pickedBytes;
    if (widget.samplePicker != null) {
      pickedBytes = await widget.samplePicker!(source);
    } else if (source == ImageSource.gallery) {
      final List<XFile> files = await _picker.pickMultiImage(imageQuality: 88);
      pickedBytes = await Future.wait(files.map((XFile f) => f.readAsBytes()));
    } else {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 88,
      );
      pickedBytes = file == null
          ? const <Uint8List>[]
          : <Uint8List>[await file.readAsBytes()];
    }

    if (!mounted || pickedBytes.isEmpty) return;
    setState(() {
      _validationError = null;
      for (final Uint8List bytes in pickedBytes) {
        if (_samples.length >= 10) break;
        _samples.add(_EditableSample(imageBytes: bytes));
      }
      _selectedIdx = _samples.length - 1;
    });
  }

  Future<void> _saveClass(AppLocalizations l10n) async {
    if (_saving) return;
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _validationError = l10n.addClassNameError);
      return;
    }
    if (_samples.length < 3 || _samples.length > 10) {
      setState(() => _validationError = l10n.addClassCountError);
      return;
    }

    setState(() {
      _saving = true;
      _validationError = null;
    });

    final String? err = await ref
        .read(prototypeBankControllerProvider.notifier)
        .addCustomClass(
          displayName: name,
          samples: _samples
              .map(
                (_EditableSample s) => CustomClassSampleInput(
                  imageBytes: s.imageBytes,
                  x1: s.x1,
                  y1: s.y1,
                  x2: s.x2,
                  y2: s.y2,
                ),
              )
              .toList(growable: false),
        );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _validationError = err;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final _EditableSample? current = _samples.isEmpty
        ? null
        : _samples[_selectedIdx.clamp(0, _samples.length - 1)];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.md,
        AppSpacing.screenPadding,
        MediaQuery.paddingOf(context).bottom + bottomInset + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.sand.withAlpha(0x38),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.addClassTitle, style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('add-class-name-field'),
              controller: _nameController,
              style: AppTextStyles.body,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.addClassNameLabel,
                hintText: l10n.addClassNameHint,
                labelStyle: AppTextStyles.caption,
                hintStyle: AppTextStyles.body.copyWith(
                  color: AppColors.sand.withAlpha(0x73),
                ),
                filled: true,
                fillColor: AppColors.sand.withAlpha(0x1F),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    AppSpacing.radiusSmallCard,
                  ),
                  borderSide: BorderSide(color: AppColors.sand.withAlpha(0x38)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    AppSpacing.radiusSmallCard,
                  ),
                  borderSide: const BorderSide(
                    color: AppColors.hotPink,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.addClassPhotoRule(_samples.length),
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('add-class-pick-camera'),
                    onPressed: _samples.length >= 10
                        ? null
                        : () => _pickSamples(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(l10n.addClassPickCamera),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('add-class-pick-gallery'),
                    onPressed: _samples.length >= 10
                        ? null
                        : () => _pickSamples(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(l10n.addClassPickGallery),
                  ),
                ),
              ],
            ),
            if (_samples.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: <Widget>[
                  for (int i = 0; i < _samples.length; i++)
                    InputChip(
                      selected: i == _selectedIdx,
                      selectedColor: AppColors.sand,
                      label: Text(
                        '#${i + 1}',
                        style: AppTextStyles.caption.copyWith(
                          color: i == _selectedIdx
                              ? AppColors.charcoal
                              : AppColors.sand,
                        ),
                      ),
                      onSelected: (_) => setState(() => _selectedIdx = i),
                      onDeleted: () => setState(() {
                        _samples.removeAt(i);
                        if (_selectedIdx >= _samples.length &&
                            _samples.isNotEmpty) {
                          _selectedIdx = _samples.length - 1;
                        }
                      }),
                    ),
                ],
              ),
            ],
            if (current != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(l10n.addClassCropAdjustTitle, style: AppTextStyles.caption),
              const SizedBox(height: AppSpacing.xs),
              Container(
                height: 112,
                decoration: BoxDecoration(
                  color: AppColors.sand.withAlpha(0x1F),
                  borderRadius: BorderRadius.circular(
                    AppSpacing.radiusSmallCard,
                  ),
                  border: Border.all(color: AppColors.sand.withAlpha(0x38)),
                ),
                child: CustomPaint(
                  painter: _ProposedBoxPainter(
                    x1: current.x1,
                    y1: current.y1,
                    x2: current.x2,
                    y2: current.y2,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.crop_free_rounded,
                      color: AppColors.sand.withAlpha(0x73),
                    ),
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Slider(
                      value: current.x1,
                      min: 0.05,
                      max: 0.45,
                      activeColor: AppColors.hotPink,
                      onChanged: (double v) => setState(() => current.x1 = v),
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: current.x2,
                      min: 0.55,
                      max: 0.95,
                      activeColor: AppColors.hotPink,
                      onChanged: (double v) => setState(() => current.x2 = v),
                    ),
                  ),
                ],
              ),
            ],
            if (_validationError != null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  _validationError!,
                  style: AppTextStyles.body.copyWith(color: AppColors.hotPink),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              key: const Key('add-class-save-button'),
              onPressed: _saving ? null : () => _saveClass(l10n),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.charcoal,
                      ),
                    )
                  : Text(l10n.addClassSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableSample {
  _EditableSample({required this.imageBytes});

  final Uint8List imageBytes;
  double x1 = 0.15;
  double y1 = 0.15;
  double x2 = 0.85;
  double y2 = 0.85;
}

class _ProposedBoxPainter extends CustomPainter {
  const _ProposedBoxPainter({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });

  final double x1;
  final double y1;
  final double x2;
  final double y2;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Rect.fromLTRB(
      x1 * size.width,
      y1 * size.height,
      x2 * size.width,
      y2 * size.height,
    );
    final Paint paint = Paint()
      ..color = AppColors.hotPink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect,
        const Radius.circular(AppSpacing.radiusBox),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProposedBoxPainter oldDelegate) {
    return x1 != oldDelegate.x1 ||
        y1 != oldDelegate.y1 ||
        x2 != oldDelegate.x2 ||
        y2 != oldDelegate.y2;
  }
}
