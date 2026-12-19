import 'dart:io';
import 'package:path_provider/path_provider.dart';

class PlantPhotoStorage {
  Future<String> persist(String sourcePath, String plantId) async {
    final source = File(sourcePath);
    if (!await source.exists()) throw FileSystemException('Foto de origem não encontrada', sourcePath);
    final directory = await getApplicationDocumentsDirectory();
    final photos = Directory('${directory.path}/plant_photos');
    await photos.create(recursive: true);
    final extension = sourcePath.contains('.') ? sourcePath.split('.').last : 'jpg';
    final safeId = plantId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final destination = '${photos.path}/${safeId}_${DateTime.now().microsecondsSinceEpoch}.$extension';
    return (await source.copy(destination)).path;
  }

  Future<String> persistBytes(List<int> bytes, String plantId, {String extension = 'jpg'}) async {
    if (bytes.isEmpty) {
      throw const FormatException('O arquivo de fotografia está vazio.');
    }
    final safeExtension = extension.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final normalizedExtension = safeExtension.isEmpty ? 'jpg' : safeExtension;
    final directory = await getApplicationDocumentsDirectory();
    final photos = Directory('${directory.path}/plant_photos');
    await photos.create(recursive: true);
    final safeId = plantId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final destination = File('${photos.path}/${safeId}_${DateTime.now().microsecondsSinceEpoch}.$normalizedExtension');
    await destination.writeAsBytes(bytes, flush: true);
    return destination.path;
  }

}

  Future<String> persistBytes(List<int> bytes, String plantId, {String extension = 'jpg'}) async {
    if (bytes.isEmpty) {
      throw const FormatException('O arquivo de fotografia está vazio.');
    }
    final safeExtension = extension.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final normalizedExtension = safeExtension.isEmpty ? 'jpg' : safeExtension;
    final directory = await getApplicationDocumentsDirectory();
    final photos = Directory('${directory.path}/plant_photos');
    await photos.create(recursive: true);
    final safeId = plantId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final destination = File('${photos.path}/${safeId}_${DateTime.now().microsecondsSinceEpoch}.$normalizedExtension');
    await destination.writeAsBytes(bytes, flush: true);
    return destination.path;
  }
