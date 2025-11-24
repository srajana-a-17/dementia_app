import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PillScheduleScreen extends StatelessWidget {
  const PillScheduleScreen({Key? key}) : super(key: key);

  Future<void> _completeTask(String reminderId, String title) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      // Mark as completed in database
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('reminders')
          .doc(reminderId)
          .update({'completed': true});

      // Log the action so Caregiver sees it
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('logs')
          .add({
        'action': 'Patient took medicine: $title',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
          title: const Text("My Medicine"),
          backgroundColor: Colors.green,
          foregroundColor: Colors.white
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('reminders')
            .orderBy('time') // Sort by time (e.g., 9:00 AM first)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(
                child: Text("No medicines scheduled for today.", style: TextStyle(fontSize: 20))
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var data = docs[index].data() as Map<String, dynamic>;
              String docId = docs[index].id;
              bool isDone = data['completed'] ?? false;

              return Card(
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 16),
                color: isDone ? Colors.green[50] : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(20),
                  leading: Icon(
                    isDone ? Icons.check_circle : Icons.access_time_filled,
                    size: 40,
                    color: isDone ? Colors.green : Colors.orange,
                  ),
                  title: Text(
                    data['title'] ?? 'Medicine',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                      color: isDone ? Colors.grey : Colors.black,
                    ),
                  ),
                  subtitle: Text(
                    data['time'] ?? '',
                    style: const TextStyle(fontSize: 20, color: Colors.teal),
                  ),
                  trailing: isDone
                      ? null
                      : ElevatedButton(
                    onPressed: () => _completeTask(docId, data['title']),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                    child: const Text("TAKE", style: TextStyle(color: Colors.white)),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}