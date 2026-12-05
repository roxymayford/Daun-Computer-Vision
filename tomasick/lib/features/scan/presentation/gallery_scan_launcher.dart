import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../../app/router.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../result/domain/result_exit.dart';
import '../../result/domain/still_scan_input.dart';
import '../data/image_picker_gallery_repository.dart';
import 'scan_lifecycle_controller.dart';

/// Result of invoking [launchGalleryScan].
typedef GalleryScanLaunchResult = ({bool pushed, ResultExit? exit});

/// Shared helper to pick a still leaf photo from gallery and push `SCR-04`
/// (`FR-06`, `FR-25`).
Future<GalleryScanLaunchResult> launchGalleryScan({
  required BuildContext context,
  required WidgetRef ref,
  void Function(String message)? onErrorMessage,
}) async {
  final ScanLifecycleController lifecycleController = ref.read(
    scanLifecycleControllerProvider.notifier,
  );
  lifecycleController.setRouteCovered(true);
  try {
    final Result<Uint8List?, Failure> picked = await ref
        .read(galleryImagePickerProvider)
        .pickImageBytes();
    if (!context.mounted) {
      return (pushed: false, exit: null);
    }

    bool pushed = false;
    ResultExit? exit;
    await picked.when(
      success: (Uint8List? bytes) async {
        if (bytes == null || bytes.isEmpty) return;
        pushed = true;
        exit = await context.push<ResultExit>(
          AppRoutes.scanResult,
          extra: StillScanInput(imageBytes: bytes, source: ScanSource.gallery),
        );
      },
      failure: (Failure _) async {
        final String msg = AppLocalizations.of(context).scanGalleryError;
        if (onErrorMessage != null) {
          onErrorMessage(msg);
        } else {
          final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
            context,
          );
          messenger
            ?..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(msg)));
        }
      },
    );
    return (pushed: pushed, exit: exit);
  } finally {
    if (context.mounted) {
      lifecycleController.setRouteCovered(false);
    }
  }
}
