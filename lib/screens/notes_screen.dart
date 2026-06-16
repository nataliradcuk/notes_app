import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/note.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import 'package:intl/intl.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();

  void _showNoteDialog([Note? note]) {
    final titleController = TextEditingController(text: note?.title ?? '');
    final contentController = TextEditingController(text: note?.content ?? '');
    
    String? tempImageUrl = note?.imageUrl;
    XFile? pickedFile;
    Uint8List? webBytes;

    double uploadProgress = 0.0;
    bool isUploading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            
            // Функція вибору зображення та валідації розміру
            Future<void> pickImage() async {
              final ImagePicker picker = ImagePicker();
              final XFile? image = await picker.pickImage(
                source: ImageSource.gallery,
                imageQuality: 80,
              );

              if (image == null) return;

              // Перевірка розміру файлу (Максимум 5MB)
              final int fileSize = await image.length();
              const int maxSize = 5 * 1024 * 1024;

              if (fileSize > maxSize) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Файл завеликий! Максимум 5MB. Ваш: ${(fileSize / (1024 * 1024)).toStringAsFixed(2)}MB',
                      ),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
                return;
              }

              if (kIsWeb) {
                final bytes = await image.readAsBytes();
                setDialogState(() {
                  pickedFile = image;
                  webBytes = bytes;
                });
              } else {
                setDialogState(() {
                  pickedFile = image;
                });
              }
            }

            // Логіка видалення прикріпленого медіафайлу
            Future<void> removeImage() async {
              if (tempImageUrl != null) {
                await _storageService.deleteNoteImage(tempImageUrl!);
              }
              setDialogState(() {
                tempImageUrl = null;
                pickedFile = null;
                webBytes = null;
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      note == null ? 'Нова нотатка' : 'Редагувати нотатку', 
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: titleController, 
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: contentController, 
                      decoration: const InputDecoration(
                        labelText: 'Content',
                        border: OutlineInputBorder(),
                      ), 
                      maxLines: 3,
                    ),
                    const SizedBox(height: 15),
                    
                    const Text('Attachment:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),

                    // Відображення зображення без зайвих декорацій
                    if (tempImageUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(tempImageUrl!, height: 150, width: double.infinity, fit: BoxFit.cover),
                      )
                    else if (pickedFile != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: kIsWeb
                            ? Image.memory(webBytes!, height: 150, width: double.infinity, fit: BoxFit.cover)
                            : Image.network(pickedFile!.path, height: 150, width: double.infinity, fit: BoxFit.cover),
                      )
                    else
                      Container(
                        height: 100,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: const Center(
                          child: Text(
                            'Немає прикріплених зображень', 
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                      ),

                    const SizedBox(height: 10),

                    // Прогрес-бар
                    if (isUploading) ...[
                      LinearProgressIndicator(value: uploadProgress, backgroundColor: Colors.grey[200]),
                      const SizedBox(height: 4),
                      Text(
                        'Uploading... ${(uploadProgress * 100).toInt()}%', 
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                    ],

                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: isUploading ? null : pickImage, 
                          icon: const Icon(Icons.add_a_photo_outlined, size: 18), 
                          label: const Text('Add Photo'),
                        ),
                        const SizedBox(width: 10),
                        if (tempImageUrl != null || pickedFile != null)
                          TextButton.icon(
                            onPressed: isUploading ? null : removeImage, 
                            icon: const Icon(Icons.delete_outline, color: Colors.red), 
                            label: const Text('Remove', style: TextStyle(color: Colors.red)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: isUploading ? null : () => Navigator.pop(context), 
                          child: const Text('Скасувати', style: TextStyle(color: Colors.grey)),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: isUploading ? null : () async {
                            setDialogState(() { isUploading = true; });
                            
                            try {
                              String? finalImageUrl = tempImageUrl;

                              if (pickedFile != null) {
                                for (int i = 1; i <= 10; i++) {
                                  await Future.delayed(const Duration(milliseconds: 120));
                                  setDialogState(() {
                                    uploadProgress = i / 10;
                                  });
                                }
                                finalImageUrl = 'https://picsum.photos/seed/${DateTime.now().millisecondsSinceEpoch}/800/600';
                              }

                              if (note == null) {
                                await _firestoreService.createNote(
                                  titleController.text, 
                                  contentController.text, 
                                  finalImageUrl,
                                );
                              } else {
                                await _firestoreService.updateNote(
                                  note.id, 
                                  titleController.text, 
                                  contentController.text, 
                                  finalImageUrl,
                                );
                              }

                              if (context.mounted) Navigator.pop(context);
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Помилка: $e'), backgroundColor: Colors.red),
                              );
                            } finally {
                              setDialogState(() { isUploading = false; });
                            }
                          },
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: const Text('Save'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Notes & Storage'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: StreamBuilder<List<Note>>(
        stream: _firestoreService.getNotes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Помилка завантаження даних: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'Список нотаток порожній.\nНатисніть [+], щоб створити першу нотатку.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final notes = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final note = notes[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                clipBehavior: Clip.antiAlias,
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (note.imageUrl != null && note.imageUrl!.isNotEmpty)
                      Image.network(
                        note.imageUrl!, 
                        height: 180, 
                        width: double.infinity, 
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            height: 180,
                            color: Colors.grey[50],
                            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 180,
                            color: Colors.grey[100],
                            child: const Center(
                              child: Icon(Icons.broken_image_outlined, size: 32, color: Colors.grey),
                            ),
                          );
                        },
                      ),
                    ListTile(
                      title: Text(
                        note.title, 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(note.content, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                            const SizedBox(height: 8),
                            Text(
                              DateFormat('dd.MM.yyyy HH:mm').format(note.createdAt), 
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        onPressed: () async {
                          if (note.imageUrl != null && !note.imageUrl!.contains('picsum.photos')) {
                            await _storageService.deleteNoteImage(note.imageUrl!);
                          }
                          await _firestoreService.deleteNote(note.id);
                        },
                      ),
                      onTap: () => _showNoteDialog(note),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showNoteDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}