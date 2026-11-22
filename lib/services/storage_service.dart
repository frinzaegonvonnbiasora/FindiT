import 'dart:async';
import 'dart:convert';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = const Uuid();

  /// Maximum raw byte size that can safely be persisted as a base64 Data URI
  /// fallback inside a Firestore item document (staying comfortably under 1 MB).
  static const int _maxInlineFallbackBytes = 680 * 1024;

  /// Remember hard Storage configuration/permission failures during the session
  /// so subsequent publishes do not re-wait on an unavailable Storage bucket.
  bool _storageUnavailable = false;

  /// Attempts to upload to Firebase Cloud Storage with a snappy timeout.
  /// Returns the public download URL, or `''` if Storage is unavailable/slow.
  Future<String> uploadToCloudStorageOnly({
    required XFile pickedFile,
    required String userId,
    Uint8List? imageBytes,
  }) async {
    if (_storageUnavailable) return '';

    try {
      final Uint8List bytes = imageBytes ?? await pickedFile.readAsBytes();
      final extension = _extractExtension(pickedFile.name);
      final fileName = '${_uuid.v4()}.$extension';
      final storageRef = _storage
          .ref()
          .child('items')
          .child(userId)
          .child(fileName);

      final metadata = SettableMetadata(
        contentType: 'image/$extension',
        customMetadata: {
          'uploadedBy': userId,
          'originalName': pickedFile.name,
        },
      );

      final UploadTask uploadTask = storageRef.putData(bytes, metadata);

      final TaskSnapshot snapshot = await uploadTask.timeout(
        const Duration(seconds: 4),
        onTimeout: () =>
            throw TimeoutException('Storage upload timed out after 4 seconds.'),
      );
      final String downloadUrl = await snapshot.ref.getDownloadURL().timeout(
        const Duration(seconds: 3),
        onTimeout: () => throw TimeoutException(
          'Storage getDownloadURL timed out after 3 seconds.',
        ),
      );
      return downloadUrl;
    } on FirebaseException catch (e) {
      debugPrint('[StorageService] Firebase Storage notice [${e.code}]: ${e.message}');
      if (e.code == 'unauthorized' ||
          e.code == 'unauthenticated' ||
          e.code == 'bucket-not-found' ||
          e.code == 'project-not-found' ||
          e.code == 'retry-limit-exceeded') {
        _storageUnavailable = true;
      }
      return '';
    } catch (e) {
      debugPrint('[StorageService] Image upload notice: $e');
      return '';
    }
  }

  /// Uploads an XFile (using bytes cleanly across both Web and Android) and returns
  /// the Firebase Storage download URL, falling back to a persistent Data URI
  /// when Storage upload fails or times out so picked photos are preserved.
  Future<String> uploadItemImage({
    required XFile pickedFile,
    required String userId,
    Uint8List? imageBytes,
  }) async {
    final Uint8List? bytes = imageBytes ?? await _safeReadBytes(pickedFile);
    final cloudUrl = await uploadToCloudStorageOnly(
      pickedFile: pickedFile,
      userId: userId,
      imageBytes: bytes,
    );
    if (cloudUrl.isNotEmpty) {
      return cloudUrl;
    }
    return buildDataUriFallback(
      pickedFile: pickedFile,
      imageBytes: bytes,
    );
  }

  Future<Uint8List?> _safeReadBytes(XFile pickedFile) async {
    try {
      return await pickedFile.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  /// Builds a persistent `data:image/...;base64,...` URI from the picked image
  /// bytes when Cloud Storage is unavailable, so images survive in Firestore/memory.
  Future<String> buildDataUriFallback({
    required XFile pickedFile,
    Uint8List? imageBytes,
  }) async {
    try {
      final Uint8List bytes = imageBytes ?? await pickedFile.readAsBytes();
      if (bytes.isEmpty || bytes.lengthInBytes > _maxInlineFallbackBytes) {
        debugPrint(
          '[StorageService] Inline image fallback skipped (size=${bytes.lengthInBytes} bytes).',
        );
        return '';
      }
      final ext = _extractExtension(pickedFile.name);
      return 'data:image/$ext;base64,${base64Encode(bytes)}';
    } catch (e) {
      debugPrint('[StorageService] Inline fallback error: $e');
      return '';
    }
  }

  /// Deletes an uploaded image from Firebase Storage by its URL if it exists
  Future<void> deleteImageByUrl(String imageUrl) async {
    if (imageUrl.isEmpty || !imageUrl.contains('firebasestorage.googleapis.com')) {
      return;
    }
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete().timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint('Non-fatal storage cleanup error: $e');
    }
  }

  String _extractExtension(String fileName) {
    final parts = fileName.split('.');
    if (parts.length > 1) {
      final ext = parts.last.toLowerCase();
      if (['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
        return ext == 'jpg' ? 'jpeg' : ext;
      }
    }
    return 'jpeg';
  }
}
