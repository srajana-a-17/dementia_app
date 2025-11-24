import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart';
import '../screens/role_selection.dart';
import '../screens/patient_dashboard.dart';
import '../screens/caregiver_dashboard.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Listen to Auth State (Logged In vs Logged Out)
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 1. Waiting for Firebase to initialize
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // 2. User is Logged In -> Now check if they have a saved role on this device
        if (snapshot.hasData) {
          return const RoleCheckWrapper();
        }

        // 3. User is NOT Logged In -> Show Login Screen
        return const LoginScreen();
      },
    );
  }
}

/// This widget checks the local phone storage to see if a role was previously picked
class RoleCheckWrapper extends StatefulWidget {
  const RoleCheckWrapper({Key? key}) : super(key: key);

  @override
  _RoleCheckWrapperState createState() => _RoleCheckWrapperState();
}

class _RoleCheckWrapperState extends State<RoleCheckWrapper> {
  String? _role;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkRole();
  }

  Future<void> _checkRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      // Try to get the saved role ('patient' or 'caregiver')
      _role = prefs.getString('user_role');
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // If 'patient' was saved, go straight to Patient Dashboard
    if (_role == 'patient') {
      return const PatientDashboard();
    }
    // If 'caregiver' was saved, go straight to Caregiver Dashboard
    else if (_role == 'caregiver') {
      return const CaregiverDashboard();
    }

    // If no role is saved (first time), show the Selection Screen
    return const RoleSelectionScreen();
  }
}