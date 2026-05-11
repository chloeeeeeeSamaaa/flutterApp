import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  final ImagePicker _picker = ImagePicker();

  // Per-account key so different logins never share the same photo
  static String _prefKey(String uid) => 'local_photo_$uid';

  // ── Image picking ──────────────────────────────────────────
  Future<File?> pickImage({bool fromCamera = false}) async {
    final XFile? picked = await _picker.pickImage(
      source:
          fromCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 512,
      maxHeight: 512,
    );
    if (picked == null) return null;
    return File(picked.path);
  }

  // ── Save locally ───────────────────────────────────────────
  // Copies the picked file into app documents so it persists
  // across app restarts. Returns the saved absolute path.
  Future<String?> saveLocalPhoto({
    required String uid,
    required File imageFile,
    void Function(double progress)? onProgress,
  }) async {
    try {
      onProgress?.call(0.1);
      final dir = await getApplicationDocumentsDirectory();
      final photoDir =
          Directory('${dir.path}/profile_photos');
      await photoDir.create(recursive: true);

      onProgress?.call(0.4);
      final dest = '${photoDir.path}/$uid.jpg';
      await imageFile.copy(dest);

      onProgress?.call(0.85);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey(uid), dest);

      onProgress?.call(1.0);
      return dest;
    } catch (_) {
      return null;
    }
  }

  // ── Retrieve path ──────────────────────────────────────────
  Future<String?> getLocalPhotoPath(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_prefKey(uid));
    // Verify the file still exists (e.g. not wiped externally)
    if (path != null && File(path).existsSync()) return path;
    return null;
  }

  // ── Remove ─────────────────────────────────────────────────
  Future<void> removeLocalPhoto(String uid) async {
    final path = await getLocalPhotoPath(uid);
    if (path != null) {
      try {
        await File(path).delete();
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey(uid));
  }

  // ── Logout cleanup ─────────────────────────────────────────
  // Photo files are kept; only clears any old global cache key
  Future<void> clearCache() async {}
}
