/// Metadata for one selectable on-device detection model (`models.json`).
class ModelDescriptor {
  /// Creates a [ModelDescriptor].
  const ModelDescriptor({
    required this.modelId,
    required this.name,
    required this.version,
    required this.runtime,
    required this.inputSize,
    required this.supportsCustomClasses,
    required this.baseClasses,
    this.bundledAsset,
    this.localPath,
    this.installed = false,
  });

  /// Stable model identifier used across `models.json` and `PrototypeBank`.
  final String modelId;

  /// Human-readable display name shown in the model switcher.
  final String name;

  /// Semantic version string of this model release.
  final String version;

  /// Inference runtime identifier (e.g. `litert`).
  final String runtime;

  /// Square model input resolution (e.g. `640`).
  final int inputSize;

  /// Whether this model exposes an embedding head for custom user classes.
  final bool supportsCustomClasses;

  /// Canonical base classes shipped inside the model weights.
  final List<String> baseClasses;

  /// Optional bundled Flutter asset path copied on first launch.
  final String? bundledAsset;

  /// Local filesystem path after extraction or package import.
  final String? localPath;

  /// Whether the model binary is ready on local app storage.
  final bool installed;

  /// Returns a copy with updated installation fields.
  ModelDescriptor copyWith({
    String? name,
    String? version,
    String? runtime,
    int? inputSize,
    bool? supportsCustomClasses,
    List<String>? baseClasses,
    String? bundledAsset,
    String? localPath,
    bool? installed,
  }) {
    return ModelDescriptor(
      modelId: modelId,
      name: name ?? this.name,
      version: version ?? this.version,
      runtime: runtime ?? this.runtime,
      inputSize: inputSize ?? this.inputSize,
      supportsCustomClasses:
          supportsCustomClasses ?? this.supportsCustomClasses,
      baseClasses: baseClasses ?? this.baseClasses,
      bundledAsset: bundledAsset ?? this.bundledAsset,
      localPath: localPath ?? this.localPath,
      installed: installed ?? this.installed,
    );
  }

  /// Parses a [ModelDescriptor] from decoded JSON map.
  factory ModelDescriptor.fromJson(Map<String, dynamic> json) {
    return ModelDescriptor(
      modelId: json['model_id'] as String,
      name: json['name'] as String,
      version: json['version'] as String,
      runtime: (json['runtime'] as String?) ?? 'litert',
      inputSize: (json['input_size'] as num).toInt(),
      supportsCustomClasses:
          (json['supports_custom_classes'] as bool?) ?? false,
      baseClasses:
          ((json['base_classes'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false),
      bundledAsset: json['bundled_asset'] as String?,
      localPath: json['local_path'] as String?,
      installed: (json['installed'] as bool?) ?? false,
    );
  }

  /// Serializes this [ModelDescriptor] into a JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'model_id': modelId,
    'name': name,
    'version': version,
    'runtime': runtime,
    'input_size': inputSize,
    'supports_custom_classes': supportsCustomClasses,
    'base_classes': baseClasses,
    'bundled_asset': bundledAsset,
    'local_path': localPath,
    'installed': installed,
  };
}

/// Manifest schema embedded inside an imported `.zip` model bundle (`manifest.json`).
class ModelPackageManifest {
  /// Creates a [ModelPackageManifest].
  const ModelPackageManifest({
    required this.modelId,
    required this.name,
    required this.version,
    required this.runtime,
    required this.inputSize,
    required this.supportsCustomClasses,
    required this.modelFile,
    required this.checksumSha256,
    required this.baseClasses,
  });

  /// Identifier of the packaged model.
  final String modelId;

  /// Display name of the packaged model.
  final String name;

  /// Version string recorded in the manifest.
  final String version;

  /// Target runtime (must be `litert`).
  final String runtime;

  /// Square input dimension (e.g. `640`).
  final int inputSize;

  /// Whether custom user prototypes are supported.
  final bool supportsCustomClasses;

  /// Relative filename of the `.tflite` payload inside the `.zip` archive.
  final String modelFile;

  /// Expected lowercase hex SHA-256 checksum of [modelFile].
  final String checksumSha256;

  /// Base class IDs covered by the model.
  final List<String> baseClasses;

  /// Parses and validates required manifest fields.
  factory ModelPackageManifest.fromJson(Map<String, dynamic> json) {
    final String modelId = (json['model_id'] as String? ?? '').trim();
    final String name = (json['name'] as String? ?? '').trim();
    final String version = (json['version'] as String? ?? '').trim();
    final String runtime = (json['runtime'] as String? ?? 'litert').trim();
    final int inputSize = (json['input_size'] as num?)?.toInt() ?? 0;
    final String modelFile = (json['model_file'] as String? ?? '').trim();
    final String checksum = (json['checksum_sha256'] as String? ?? '')
        .trim()
        .toLowerCase();

    if (modelId.isEmpty ||
        name.isEmpty ||
        version.isEmpty ||
        inputSize <= 0 ||
        modelFile.isEmpty ||
        checksum.length != 64) {
      throw const FormatException('Manifest paket model tidak lengkap.');
    }

    return ModelPackageManifest(
      modelId: modelId,
      name: name,
      version: version,
      runtime: runtime,
      inputSize: inputSize,
      supportsCustomClasses: (json['supports_custom_classes'] as bool?) ?? true,
      modelFile: modelFile,
      checksumSha256: checksum,
      baseClasses:
          ((json['base_classes'] as List<dynamic>?) ?? const <dynamic>[])
              .map((dynamic e) => e.toString())
              .toList(growable: false),
    );
  }

  /// Converts this validated manifest into an installed [ModelDescriptor].
  ModelDescriptor toDescriptor({required String localPath}) {
    return ModelDescriptor(
      modelId: modelId,
      name: name,
      version: version,
      runtime: runtime,
      inputSize: inputSize,
      supportsCustomClasses: supportsCustomClasses,
      baseClasses: baseClasses,
      localPath: localPath,
      installed: true,
    );
  }
}
