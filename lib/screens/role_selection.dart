import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Needed to save role
import 'patient_dashboard.dart';
import 'caregiver_dashboard.dart';
import '../widgets/role_button.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({Key? key}) : super(key: key);

  // Helper to save role locally and then navigate
  Future<void> _selectRole(BuildContext context, String role) async {
    // 1. Save the choice locally on the device
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_role', role);

    // 2. Navigate to the correct dashboard
    if (role == 'patient') {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PatientDashboard()));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CaregiverDashboard()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Select Mode"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
            tooltip: 'Logout',
          )
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("Who is using this device?", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const Text("(This will be remembered)", style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 40),

              // Patient Button
              RoleButton(
                icon: Icons.person,
                label: "PATIENT",
                color: Colors.teal,
                onTap: () => _selectRole(context, 'patient'),
              ),

              const SizedBox(height: 20),

              // Caregiver Button
              RoleButton(
                icon: Icons.medical_services,
                label: "CAREGIVER",
                color: Colors.indigo,
                onTap: () => _selectRole(context, 'caregiver'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}