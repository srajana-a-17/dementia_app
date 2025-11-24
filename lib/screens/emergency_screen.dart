import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({Key? key}) : super(key: key);

  @override
  _EmergencyScreenState createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  String _status = "Locating...";

  @override
  void initState() {
    super.initState();
    _activateEmergencyMode();
  }

  Future<void> _activateEmergencyMode() async {
    // 1. Check Permissions
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if(mounted) setState(() => _status = "Location permission denied.");
        return;
      }
    }

    // 2. Get GPS Location & Send Alert
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('logs')
            .add({
          'action': 'SOS: Patient is Lost!',
          'lat': position.latitude,
          'lng': position.longitude,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }

      if (mounted) {
        setState(() {
          _status = "Alert Sent to Caregiver.\nStay where you are.";
        });
      }
    } catch (e) {
      if (mounted) setState(() => _status = "Error sending location: $e");
    }
  }

  Future<void> _callCaregiver() async {
    // 1. Fetch the saved number from Firestore
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Show feedback that we are looking up the number
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Looking up Caregiver number...")),
    );

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      String phoneNumber = "911"; // Default backup

      if (doc.exists && doc.data()!.containsKey('emergency_phone')) {
        phoneNumber = doc.data()!['emergency_phone'];
      }

      // Show which number we found (Debugging)
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Calling: $phoneNumber")),
      );

      // 2. Call that number
      final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);

      // FIX: Directly try to launch without checking 'canLaunchUrl'
      // This fixes issues on Android 11+ where checks return false falsely
      await launchUrl(launchUri);

    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Call failed: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.redAccent,
      appBar: AppBar(
          title: const Text("EMERGENCY MODE"),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.warning_amber_rounded, size: 100, color: Colors.white),
              const SizedBox(height: 20),
              const Text("I NEED HELP",
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 30),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  children: const [
                    Text("I have memory loss.", style: TextStyle(fontSize: 20)),
                    SizedBox(height: 10),
                    Text("Please help me call my caregiver.", style: TextStyle(fontSize: 18, color: Colors.grey)),
                  ],
                ),
              ),

              const SizedBox(height: 40),
              Text(_status, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 70,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.phone, size: 40),
                  label: const Text("CALL CAREGIVER", style: TextStyle(fontSize: 24)),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.red),
                  onPressed: _callCaregiver,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}