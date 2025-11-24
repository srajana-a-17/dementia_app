import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:intl/intl.dart';
import 'auth/auth_gate.dart';

// --- MAIN ENTRY POINT ---
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  print("--- APP STARTING ---");

  try {
    // FORCE CONNECTION WITH MANUAL KEYS
    // Replace the strings below with the values from your Firebase Console
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyCfOamSVHat7pkM0c-F7UzaZETHTHq9btg",
        appId: "1:312873045434:android:af4347634a9e840eba6183",
        messagingSenderId: "312873045434",
        projectId: "dismentia-app",

        // These can be left blank/null for Android usually,
        // but if you have them, fill them in.
        storageBucket: "dismentia-app.firebasestorage.app",
      ),
    );
    print("--- FIREBASE CONNECTED SUCCESSFULLY ---");
  } catch (e) {
    print("--- FIREBASE ERROR: $e ---");
  }

  runApp(const DementiaCareApp());
}

class DementiaCareApp extends StatelessWidget {
  const DementiaCareApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Memory Companion',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}