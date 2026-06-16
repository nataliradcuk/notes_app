import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Завантаження фото з метаданими та відстеженням прогресу
  UploadTask uploadNoteImage({
    required String filePath,
    required Uint8List? webBytes,
    required String noteId,
  }) {
    final String fileName = 'image_${DateTime.now().millisecondsSinceEpoch}.jpg';
    
    // Створюємо референс у Storage
    final Reference ref = _storage
        .ref()
        .child('global_notes')
        .child(noteId)
        .child(fileName);

    // Створюємо кастомні метадані (TODO 8)
    final SettableMetadata metadata = SettableMetadata(
      contentType: 'image/jpeg',
      customMetadata: {
        'noteId': noteId,
        'uploadedAt': DateTime.now().toIso8601String(),
      },
    );

    // Підтримка кросплатформності (Web та Mobile)
    if (kIsWeb && webBytes != null) {
      return ref.putData(webBytes, metadata);
    } else {
      return ref.putFile(File(filePath), metadata);
    }
  }

  // Видалення зображення за його URL (TODO 6)
  Future<void> deleteNoteImage(String imageUrl) async {
    try {
      final Reference ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      debugPrint('Error deleting image or image not found: $e');
    }
  }
}