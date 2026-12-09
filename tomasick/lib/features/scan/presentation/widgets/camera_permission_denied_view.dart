import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/camera_permission_state.dart';

/// `SCR-08`: Camera permission denied state displayed inside `SCR-02` (`FR-22`).
class CameraPermissionDeniedView extends StatelessWidget {
  /// Creates [CameraPermissionDeniedView].
  const CameraPermissionDeniedView({
    super.key,
    required this.permissionState,
    required this.onRequestPermission,
    required this.onOpenSettings,
    required this.onPickGallery,
  });

  /// Current denied state (`denied` or `permanentlyDenied`).
  final CameraPermissionState permissionState;

  /// Called when user taps "Izinkan kamera".
  final VoidCallback onRequestPermission;

  /// Called when user taps "Buka pengaturan".
  final VoidCallback onOpenSettings;

  /// Called when user taps "Pilih dari galeri".
  final VoidCallback onPickGallery;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool isPermanent =
        permissionState == CameraPermissionState.permanentlyDenied;
    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom +
        AppSpacing.navHeight +
        AppSpacing.navFabRaise +
        AppSpacing.xxl;

    return ColoredBox(
      color: AppColors.charcoal,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.xxl,
              AppSpacing.screenPadding,
              bottomClearance,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xxl),
                decoration: BoxDecoration(
                  color: AppColors.charcoal,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                  border: Border.all(color: AppColors.sand.withAlpha(0x38)),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.charcoal.withAlpha(0x66),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: AppColors.sand,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.eco_rounded,
                        size: 36,
                        color: AppColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      l10n.permissionDeniedTitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.h2,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.permissionDeniedBody,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.sand.withAlpha(0xB8),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: isPermanent
                            ? onOpenSettings
                            : onRequestPermission,
                        child: Text(
                          isPermanent
                              ? l10n.permissionOpenSettingsButton
                              : l10n.permissionAllowCameraButton,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onPickGallery,
                        icon: const Icon(Icons.photo_library_rounded),
                        label: Text(l10n.permissionPickGalleryButton),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
