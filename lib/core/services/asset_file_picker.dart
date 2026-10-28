import 'package:file_picker/file_picker.dart';

/// Representation of a picked asset file in memory.
class PickedAsset {
  final String name;
  final List<int> bytes;
  final int size;

  const PickedAsset({
    required this.name,
    required this.bytes,
    required this.size,
  });

  String get extension => name.split('.').last.toLowerCase();
}

/// Abstract contract for picking media assets (photos, GLB, USDZ).
abstract class AssetFilePicker {
  Future<PickedAsset?> pickFile({required List<String> allowedExtensions});
}

/// Default implementation delegating to [FilePicker].
class DefaultAssetFilePicker implements AssetFilePicker {
  const DefaultAssetFilePicker();

  @override
  Future<PickedAsset?> pickFile({required List<String> allowedExtensions}) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return null;

    return PickedAsset(
      name: file.name,
      bytes: bytes,
      size: file.size,
    );
  }
}

/// Fake implementation of [AssetFilePicker] for automated widget testing.
class FakeAssetFilePicker implements AssetFilePicker {
  PickedAsset? nextResult;

  FakeAssetFilePicker({this.nextResult});

  @override
  Future<PickedAsset?> pickFile({required List<String> allowedExtensions}) async {
    return nextResult;
  }
}
