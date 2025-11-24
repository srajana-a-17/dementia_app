import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DatabaseService {
  // Get current user ID to ensure private data
  final String? uid = FirebaseAuth.instance.currentUser?.uid;

  // References
  // Note: We handle the case where uid might be null, though AuthGate prevents this in UI
  CollectionReference get reminders {
    if (uid == null) throw Exception("User not logged in");
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('reminders');
  }

  CollectionReference get logs {
    if (uid == null) throw Exception("User not logged in");
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('logs');
  }

  Future<void> addReminder(String title, String time) async {
    await reminders.add({
      'title': title,
      'time': time,
      'completed': false,
      'timestamp': FieldValue.serverTimestamp(),
    });
    logActivity('Caregiver added: $title');
  }

  Future<void> completeReminder(String docId, String title) async {
    await reminders.doc(docId).update({'completed': true});
    logActivity('Patient completed: $title');
  }

  Future<void> logActivity(String action) async {
    await logs.add({
      'action': action,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getRemindersStream() {
    return reminders.orderBy('time').snapshots();
  }

  Stream<QuerySnapshot> getLogsStream() {
    return logs.orderBy('timestamp', descending: true).snapshots();
  }
}