import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Decoded and orientation-normalized image ready for inference & overlay rendering.
class NormalizedStillImage {
  /// Creates a [NormalizedStillImage].
  const NormalizedStillImage({
    required this.bytes,
    required this.width,
    required this.height,
  });

  /// Encoded upright image bytes.
  final Uint8List bytes;

  /// Upright width in pixels.
  final int width;

  /// Upright height in pixels.
  final int height;
}

/// Validates, bakes EXIF orientation, and caps longest side before `YOLO.predict`.
abstract final class StillImageNormalizer {
  /// Maximum longest dimension passed to single-image inference (`G-02`).
  static const int maxLongestSide = 1600;

  /// JPEG encoding quality when re-encoding rotated or oversized images.
  static const int jpegQuality = 90;

  /// Normalizes [rawBytes] in a background isolate.
  ///
  /// Returns `null` when [rawBytes] cannot be decoded into a valid image.
  static NormalizedStillImage? normalize(Uint8List rawBytes) {
    if (rawBytes.isEmpty) return null;

    final img.Decoder? decoder = img.findDecoderForData(rawBytes);
    if (decoder == null) return null;

    final img.DecodeInfo? info;
    try {
      info = decoder.startDecode(rawBytes);
    } catch (_) {
      return null;
    }
    if (info == null || info.width <= 0 || info.height <= 0) {
      return null;
    }

    int orientation = 1;
    if (decoder is img.JpegDecoder) {
      try {
        orientation = img.decodeJpgExif(rawBytes)?.imageIfd.orientation ?? 1;
      } catch (_) {
        orientation = 1;
      }
    }

    final int longestSide = math.max(info.width, info.height);
    if (orientation == 1 && longestSide <= maxLongestSide) {
      // Fast integrity check for truncated JPEGs before skipping full re-encode.
      if (decoder is! img.JpegDecoder || _hasJpegEoiMarker(rawBytes)) {
        return NormalizedStillImage(
          bytes: rawBytes,
          width: info.width,
          height: info.height,
        );
      }
    }

    final img.Image? decoded;
    try {
      decoded = img.decodeImage(rawBytes);
    } catch (_) {
      return null;
    }
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
      return null;
    }

    img.Image upright = orientation != 1
        ? img.bakeOrientation(decoded)
        : decoded;
    final int uprightLongest = math.max(upright.width, upright.height);
    if (uprightLongest > maxLongestSide) {
      final bool landscape = upright.width >= upright.height;
      upright = img.copyResize(
        upright,
        width: landscape ? maxLongestSide : null,
        height: landscape ? null : maxLongestSide,
        interpolation: img.Interpolation.linear,
      );
    }

    final Uint8List encoded = Uint8List.fromList(
      img.encodeJpg(upright, quality: jpegQuality),
    );
    return NormalizedStillImage(
      bytes: encoded,
      width: upright.width,
      height: upright.height,
    );
  }

  static bool _hasJpegEoiMarker(Uint8List bytes) {
    if (bytes.length < 4) return false;
    final int start = math.max(2, bytes.length - 64);
    for (int i = bytes.length - 2; i >= start; i--) {
      if (bytes[i] == 0xFF && bytes[i + 1] == 0xD9) {
        return true;
      }
    }
    return false;
  }
}
