import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/note.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  CollectionReference _getNotesCollection() {
    return _firestore.collection('global_notes');
  }

  Future<void> createNote(String title, String content) async {
    await _getNotesCollection().add({
      'title': title,
      'content': content,
      'userId': 'test_user_id', 
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Note>> getNotes() {
    return _getNotesCollection()
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Note.fromJson(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  Future<void> updateNote(String noteId, String title, String content) async {
    await _getNotesCollection().doc(noteId).update({
      'title': title,
      'content': content,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteNote(String noteId) async {
    await _getNotesCollection().doc(noteId).delete();
  }
}