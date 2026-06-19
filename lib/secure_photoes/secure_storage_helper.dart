import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';

class SecureStorageHelper {
  static Future<Directory> _getSecureDirectory() async {
    final appDocDir = await getApplicationDocumentsDirectory();
    // Using a normal folder name prevents directory path formatting errors
    final secureDir = Directory('${appDocDir.path}/secure_vault');
    if (!await secureDir.exists()) {
      await secureDir.create(recursive: true);
    }
    return secureDir;
  }

  static Future<File?> hidePhoto(AssetEntity asset) async {
    try {
      // 1. Fetch the raw file from the asset pointer
      final File? originalFile = await asset.file;
      if (originalFile == null) {
        debugPrint("Vault Error: Could not resolve asset file file handle.");
        return null;
      }

      final secureDir = await _getSecureDirectory();
      String fileName = asset.title ?? '';
      if (fileName.isEmpty || !fileName.contains('.')) {
        fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      }

      final String targetPath = p.join(secureDir.path, fileName);

      // 2. Copy it into the app's sandboxed private folder
      final File hiddenFile = await originalFile.copy(targetPath);

      // 3. Delete the original version from public view safely
      try {
        await PhotoManager.editor.deleteWithIds([asset.id]);
      } catch (deleteError) {
        // Keeps app alive if Android Scoped Storage throws a permission notice
        debugPrint("Note: Public file tracking deletion skipped or handled by OS: $deleteError");
      }

      return hiddenFile;
    } catch (e) {
      debugPrint("Vault Execution Error: $e");
      return null;
    }
  }

  static Future<List<File>> getHiddenPhotos() async {
    try {
      final secureDir = await _getSecureDirectory();
      final List<FileSystemEntity> entities = secureDir.listSync();
      return entities.whereType<File>().toList();
    } catch (e) {
      return [];
    }
  }

  static Future<bool> unhidePhoto(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final name = p.basename(file.path);
      // Saves the image back to the public gallery
      final AssetEntity? result = await PhotoManager.editor.saveImage(
        bytes,
        title: name,
        filename: name,
      );

      if (result != null) {
        // If successfully saved to public gallery, delete from private vault
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint("Unhide Error: $e");
      return false;
    }
  }
}
