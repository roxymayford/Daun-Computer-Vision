import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';

/// Abstraction over platform share sheet so `SCR-10` stays testable (`FR-20`).
abstract class FileSharer {
  /// Opens the native OS share sheet for [filePath].
  Future<Result<void, Failure>> shareFile({
    required String filePath,
    String? subject,
    String? text,
  });
}

/// [FileSharer] backed by `package:share_plus`.
class SharePlusFileSharer implements FileSharer {
  /// Creates a [SharePlusFileSharer].
  const SharePlusFileSharer();

  @override
  Future<Result<void, Failure>> shareFile({
    required String filePath,
    String? subject,
    String? text,
  }) async {
    try {
      final ShareResult result = await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(filePath, mimeType: 'application/zip')],
          subject: subject,
          text: text,
        ),
      );
      if (result.status == ShareResultStatus.unavailable) {
        return const Err<void, Failure>(
          StorageFailure('Layanan berbagi perangkat tidak tersedia.'),
        );
      }
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal membuka jendela berbagi perangkat.', error),
      );
    }
  }
}

/// Provides the platform [FileSharer].
final fileSharerProvider = Provider<FileSharer>(
  (Ref ref) => const SharePlusFileSharer(),
);
