import 'dart:io';
import 'dart:convert'; // To convert images to text for database storage
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart'; // To pick photos
import 'package:shared_preferences/shared_preferences.dart'; // For logout
import 'package:url_launcher/url_launcher.dart'; // To open Maps
import '../auth/auth_gate.dart'; // To navigate back on logout

class CaregiverDashboard extends StatefulWidget {
  const CaregiverDashboard({Key? key}) : super(key: key);

  @override
  _CaregiverDashboardState createState() => _CaregiverDashboardState();
}

class _CaregiverDashboardState extends State<CaregiverDashboard> {
  // Controllers for text inputs
  final _nameCtrl = TextEditingController();
  final _relationCtrl = TextEditingController();
  final _taskCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  File? _selectedImage;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedPhone();
  }

  // --- 1. EMERGENCY PHONE SETTINGS ---
  // Load existing phone number if set
  Future<void> _loadSavedPhone() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (doc.exists && doc.data()!.containsKey('emergency_phone')) {
      _phoneCtrl.text = doc.data()!['emergency_phone'];
    }
  }

  // Save new phone number to database
  Future<void> _savePhoneNumber() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && _phoneCtrl.text.isNotEmpty) {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'emergency_phone': _phoneCtrl.text
      }, SetOptions(merge: true)); // Update only the phone field

      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Emergency Number Saved")));
    }
  }

  // --- 2. FAMILY GALLERY LOGIC ---
  // Pick image from gallery and compress it
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 20, // High compression to fit in database
      maxWidth: 600,
    );
    if (pickedFile != null) {
      setState(() => _selectedImage = File(pickedFile.path));
    }
  }

  // Add member + photo to database
  Future<void> _addFamilyMember() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _nameCtrl.text.isEmpty) return;

    setState(() => _isUploading = true);

    String? imageBase64;

    // Convert Image File -> Text String
    if (_selectedImage != null) {
      try {
        List<int> imageBytes = await _selectedImage!.readAsBytes();
        imageBase64 = base64Encode(imageBytes);
      } catch (e) {
        print("Error converting image: $e");
      }
    }

    // Save to Firestore
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('faces')
        .add({
      'name': _nameCtrl.text,
      'relation': _relationCtrl.text,
      'imageBase64': imageBase64, // The image text code
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Reset form
    _nameCtrl.clear();
    _relationCtrl.clear();
    setState(() {
      _selectedImage = null;
      _isUploading = false;
    });

    if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Family Member Added")));
  }

  // --- 3. REMINDER LOGIC ---
  Future<void> _addReminder() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && _taskCtrl.text.isNotEmpty) {
      await FirebaseFirestore.instance.collection('users').doc(uid).collection('reminders').add({
        'title': _taskCtrl.text,
        'time': _timeCtrl.text,
        'completed': false,
        'timestamp': FieldValue.serverTimestamp(),
      });
      _taskCtrl.clear();
      _timeCtrl.clear();
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Reminder Added")));
    }
  }

  // --- 4. MAP LOGIC ---
  Future<void> _openMap(double lat, double lng) async {
    // Opens Google Maps with coordinates
    final Uri googleMapsUrl = Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");
    try {
      // Launch external app (Maps)
      await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not open maps")));
    }
  }

  // --- 5. LOGOUT LOGIC ---
  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Forget "Remember Me" choice
    await FirebaseAuth.instance.signOut();

    // Force user back to start
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const AuthGate()),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Caregiver Panel"),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Logout / Switch Role",
            onPressed: _logout,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- PHONE SETTINGS ---
            const Text("Emergency Settings", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: "Caregiver Phone Number", border: OutlineInputBorder())
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                    onPressed: _savePhoneNumber,
                    child: const Text("Save")
                )
              ],
            ),
            const Divider(height: 30),

            // --- ADD FAMILY ---
            const Text("Add Family Member", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo)),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            width: 80, height: 80,
                            decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(10)),
                            child: _selectedImage != null
                                ? Image.file(_selectedImage!, fit: BoxFit.cover)
                                : const Icon(Icons.add_a_photo, color: Colors.grey),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            children: [
                              TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: "Name", border: OutlineInputBorder())),
                              const SizedBox(height: 10),
                              TextField(controller: _relationCtrl, decoration: const InputDecoration(labelText: "Relation", border: OutlineInputBorder())),
                            ],
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 10),
                    _isUploading
                        ? const CircularProgressIndicator()
                        : ElevatedButton(
                      onPressed: _addFamilyMember,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 45)),
                      child: const Text("Add to Gallery"),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 30),

            // --- ADD REMINDERS ---
            const Text("Add Reminder", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo)),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    TextField(controller: _taskCtrl, decoration: const InputDecoration(labelText: "Medicine Name", border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(controller: _timeCtrl, decoration: const InputDecoration(labelText: "Time (e.g. 9:00 AM)", border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _addReminder,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 45)),
                      child: const Text("Send Reminder"),
                    )
                  ],
                ),
              ),
            ),

            const Divider(height: 40),

            // --- MONITOR LOGS ---
            const Text("Patient Alerts (Tap to open Map)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
            SizedBox(
              height: 300,
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser?.uid)
                    .collection('logs')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) return const Text("No alerts yet.");

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      var data = docs[index].data() as Map<String, dynamic>;
                      bool isEmergency = data['action'].toString().contains('SOS');

                      return ListTile(
                        leading: Icon(
                            isEmergency ? Icons.location_on : Icons.history,
                            color: isEmergency ? Colors.red : Colors.orange
                        ),
                        title: Text(
                          data['action'] ?? 'Alert',
                          style: TextStyle(
                              fontWeight: isEmergency ? FontWeight.bold : FontWeight.normal,
                              color: isEmergency ? Colors.red : Colors.black
                          ),
                        ),
                        subtitle: Text("Lat: ${data['lat'] ?? 'N/A'}, Lng: ${data['lng'] ?? 'N/A'}"),
                        trailing: const Icon(Icons.map),
                        onTap: () {
                          // Open Google Maps when tapped
                          if (data['lat'] != null && data['lng'] != null) {
                            try {
                              double lat = double.parse(data['lat'].toString());
                              double lng = double.parse(data['lng'].toString());
                              _openMap(lat, lng);
                            } catch (e) {
                              // Handle parsing error
                            }
                          }
                        },
                      );
                    },
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}