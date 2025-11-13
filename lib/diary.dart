import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

// Model class for diary entries
class DiaryEntry {
  final String id;
  final String date;
  final String title;
  final String content;

  DiaryEntry({
    required this.id,
    required this.date,
    required this.title,
    required this.content,
  });
}

class DiaryScreen extends StatelessWidget {
  const DiaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to view your diary.')),
      );
    }

    final diaryRef = FirebaseFirestore.instance
        .collection('diary')
        .doc(user.uid)
        .collection('entries')
        .orderBy('timestamp', descending: true);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.blueGrey,
        title: const Text('Diary'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: diaryRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No diary entries yet.'));
          }

          final entries = snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return DiaryEntry(
              id: doc.id,
              date: data['date'] ?? '',
              title: data['title'] ?? '',
              content: data['content'] ?? '',
            );
          }).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];

              return Card(
                color: Colors.orange.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  title: Text(entry.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                  subtitle: Text(entry.date),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DiaryDetailScreen(entry: entry),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueGrey),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddDiaryScreen(entry: entry),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          final userId = user.uid;

                          // Delete from Firestore
                          await FirebaseFirestore.instance
                              .collection('diary')
                              .doc(userId)
                              .collection('entries')
                              .doc(entry.id)
                              .delete();

                          // Delete from Realtime Database
                          await FirebaseDatabase.instance
                              .ref()
                              .child('diary')
                              .child(userId)
                              .child('entries')
                              .child(entry.id)
                              .remove();
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blueGrey,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddDiaryScreen()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class AddDiaryScreen extends StatefulWidget {
  final DiaryEntry? entry;
  const AddDiaryScreen({super.key, this.entry});

  @override
  State<AddDiaryScreen> createState() => _AddDiaryScreenState();
}

class _AddDiaryScreenState extends State<AddDiaryScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.entry != null) {
      _titleController.text = widget.entry!.title;
      _contentController.text = widget.entry!.content;
    }
  }

  Future<void> _saveEntry() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      final firestoreRef = FirebaseFirestore.instance
          .collection('diary')
          .doc(user.uid)
          .collection('entries');

      final realtimeRef = FirebaseDatabase.instance
          .ref()
          .child('diary')
          .child(user.uid)
          .child('entries');

      final date = widget.entry?.date ??
          '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';

      if (widget.entry == null) {
        // Add to Firestore
        final docRef = await firestoreRef.add({
          'title': title,
          'content': content,
          'date': date,
          'timestamp': FieldValue.serverTimestamp(),
        });

        // Mirror in Realtime Database
        await realtimeRef.child(docRef.id).set({
          'title': title,
          'content': content,
          'date': date,
          'timestamp': ServerValue.timestamp,
        });
      } else {
        // Update Firestore
        await firestoreRef.doc(widget.entry!.id).update({
          'title': title,
          'content': content,
        });

        // Update Realtime Database
        await realtimeRef.child(widget.entry!.id).update({
          'title': title,
          'content': content,
        });
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Diary saved successfully!')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving entry: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        title: Text(widget.entry == null ? 'Add New Diary' : 'Edit Diary'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _contentController,
              decoration: const InputDecoration(labelText: 'Content'),
              maxLines: 5,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueGrey,
              ),
              onPressed: _isSaving ? null : _saveEntry,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : const Text('Save'),
            )
          ],
        ),
      ),
    );
  }
}

class DiaryDetailScreen extends StatelessWidget {
  final DiaryEntry entry;
  const DiaryDetailScreen({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Diary'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Date: ${entry.date}',
                style: const TextStyle(
                    color: Colors.blueGrey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text('Title: ${entry.title}',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey)),
            const SizedBox(height: 20),
            Text('Content:\n${entry.content}',
                style: const TextStyle(fontSize: 20, color: Colors.black)),
          ],
        ),
      ),
    );
  }
}
