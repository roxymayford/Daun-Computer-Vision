import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/detection/class_ids.dart';

/// Extracts `metadata.json` from Ultralytics' appended ZIP inside a `.tflite`
/// buffer (mirrors `YOLOFileUtils.loadMetadataFromAppendedZip`).
Map<String, dynamic> _extractEmbeddedMetadataJson(Uint8List bytes) {
  final ByteData view = ByteData.sublistView(bytes);
  // Locate the last ZIP local file header (`PK\x03\x04` = 0x04034B50 LE).
  int pkOffset = -1;
  for (int i = bytes.length - 4; i >= 0; i--) {
    if (view.getUint32(i, Endian.little) == 0x04034B50) {
      final int nameLen = view.getUint16(i + 26, Endian.little);
      final int extraLen = view.getUint16(i + 28, Endian.little);
      final int nameStart = i + 30;
      if (nameStart + nameLen + extraLen <= bytes.length) {
        final String name = utf8.decode(
          bytes.sublist(nameStart, nameStart + nameLen),
        );
        if (name == 'metadata.json' ||
            name == 'TFLITE_ULTRALYTICS_METADATA.json') {
          pkOffset = i;
          break;
        }
      }
    }
  }
  if (pkOffset == -1) {
    throw StateError('Embedded metadata ZIP entry not found in best.tflite.');
  }

  final int method = view.getUint16(pkOffset + 8, Endian.little);
  int compressedSize = view.getUint32(pkOffset + 18, Endian.little);
  final int nameLen = view.getUint16(pkOffset + 26, Endian.little);
  final int extraLen = view.getUint16(pkOffset + 28, Endian.little);
  final int dataStart = pkOffset + 30 + nameLen + extraLen;

  if (compressedSize == 0) {
    // Fallback: locate central directory (`PK\x01\x02`) if data descriptor was used.
    for (int j = dataStart; j <= bytes.length - 4; j++) {
      if (view.getUint32(j, Endian.little) == 0x02014B50) {
        compressedSize = view.getUint32(j + 20, Endian.little);
        break;
      }
    }
  }

  final Uint8List payload = bytes.sublist(
    dataStart,
    dataStart + compressedSize,
  );
  final List<int> rawBytes = switch (method) {
    0 => payload,
    8 => ZLibDecoder(raw: true).convert(payload),
    _ => throw UnsupportedError('Unsupported ZIP method: $method'),
  };

  return jsonDecode(utf8.decode(rawBytes)) as Map<String, dynamic>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // T1.3 / ML-INTEGRATION §3 & §5 / OQ-1
  group('T1.3 Model metadata & tensor contract', () {
    test(
      'best.tflite embedded metadata matches imgsz, end2end, and labels',
      () async {
        final ByteData modelData = await rootBundle.load(
          'assets/models/best.tflite',
        );
        final Map<String, dynamic> metadata = _extractEmbeddedMetadataJson(
          modelData.buffer.asUint8List(),
        );

        expect(metadata['task'], 'detect');
        expect(metadata['end2end'], isTrue);
        expect(metadata['imgsz'], <int>[640, 640]);
        expect(metadata['channels'], 3);

        final Map<String, dynamic> names =
            metadata['names'] as Map<String, dynamic>;
        expect(names.length, 10);

        final List<String> metadataLabels = List<String>.generate(
          names.length,
          (index) => names['$index'] as String,
        );

        final String rawLabels = await rootBundle.loadString(
          'assets/models/labels.txt',
        );
        final List<String> fileLabels = rawLabels
            .split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList();

        expect(metadataLabels, fileLabels);
        expect(metadataLabels, canonicalClassIds);
      },
    );

    test('classIdFromIndex resolves canonical classes safely', () {
      expect(classIdFromIndex(0), 'bacterial_spot');
      expect(classIdFromIndex(2), 'healthy');
      expect(classIdFromIndex(9), 'yellow_leaf_curl');
      expect(classIdFromIndex(-1), isNull);
      expect(classIdFromIndex(10), isNull);
      expect(isHealthyClass('healthy'), isTrue);
      expect(isHealthyClass('early_blight'), isFalse);
    });
  });
}
