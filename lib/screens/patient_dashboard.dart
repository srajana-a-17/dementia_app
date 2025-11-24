import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // For Date formatting
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Needed for Context
import 'package:flutter_tts/flutter_tts.dart'; // Text-to-Speech
import 'package:speech_to_text/speech_to_text.dart' as stt; // Voice Recognition
import 'package:shared_preferences/shared_preferences.dart'; // Required for logout
import 'package:audioplayers/audioplayers.dart'; // Required for Music

// Import your service
import '../services/gemini_service.dart';


// Import screens
import 'emergency_screen.dart';
import 'faces_gallery.dart';
import 'pill_schedule_screen.dart';
import '../auth/auth_gate.dart';

class PatientDashboard extends StatefulWidget {
  const PatientDashboard({Key? key}) : super(key: key);

  @override
  _PatientDashboardState createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  // --- CONFIGURATION ---
  // ⚠️ PASTE YOUR API KEY HERE ⚠️
  final String _apiKey = 'AIzaSyAuP_PqxY_HBUe0f2rzQt9_sDtuS3WVOvc';

  // --- TOOLS ---
  late final GeminiService _aiService;
  // late final MockAIService _aiService; // Use this line instead if using Mock AI

  final FlutterTts _flutterTts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isListening = false;
  bool _isPlayingMusic = false;
  bool _isThinking = false;
  String _statusText = "Tap Mic to Speak";

  @override
  void initState() {
    super.initState();
    _initVoice();

    // Initialize the AI Service
    _aiService = GeminiService(_apiKey);
    // _aiService = MockAIService(); // Use this line if using Mock AI (No key needed)
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _initVoice() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
  }

  // --- AI LOGIC ---
  Future<void> _handleSmartCommand(String userSpeech) async {
    setState(() {
      _statusText = "Thinking...";
      _isThinking = true;
    });

    // 1. Safety First
    if (userSpeech.toLowerCase().contains("help") ||
        userSpeech.toLowerCase().contains("emergency") ||
        userSpeech.toLowerCase().contains("fell")) {
      _speak("I am activating Emergency Mode immediately.");
      Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyScreen()));
      setState(() => _isThinking = false);
      return;
    }

    try {
      // 2. Gather Context
      final uid = FirebaseAuth.instance.currentUser?.uid;
      String contextData = "User Name: Patient.";

      if (uid != null) {
        // Fetch Reminders
        final remindersSnapshot = await FirebaseFirestore.instance
            .collection('users').doc(uid).collection('reminders')
            .where('completed', isEqualTo: false).get();

        String reminderText = remindersSnapshot.docs.isEmpty
            ? "No pending reminders."
            : remindersSnapshot.docs.map((d) => "${d['title']} at ${d['time']}").join(", ");

        // Fetch Family Members
        final familySnapshot = await FirebaseFirestore.instance
            .collection('users').doc(uid).collection('faces').get();

        String familyText = familySnapshot.docs.isEmpty
            ? "No family info saved."
            : familySnapshot.docs.map((d) => "${d['name']} is the ${d['relation']}").join(", ");

        contextData += "\nPending Reminders: $reminderText.\nFamily Members: $familyText.";
      }

      // 3. Construct Prompt
      final prompt = '''
        You are a compassionate AI companion for a person with dementia.
        CONTEXT: $contextData
        USER SAID: "$userSpeech"
        
        INSTRUCTIONS:
        - Reply simply (max 20 words).
        - If asking for Music: "ACTION_MUSIC".
        - If asking for Photos: "ACTION_GALLERY".
        - If asking for Pills: "ACTION_PILLS".
      ''';

      // 4. Call the Service
      // This now calls the generateText method in your separate service file
      String aiReply = await _aiService.generateText(prompt);

      // 5. Handle Actions
      if (aiReply.contains("ACTION_MUSIC")) {
        _playMusic();
      } else if (aiReply.contains("ACTION_GALLERY")) {
        _speak("Opening your family photos.");
        Navigator.push(context, MaterialPageRoute(builder: (_) => const FacesGalleryScreen()));
      } else if (aiReply.contains("ACTION_PILLS")) {
        _speak("Opening your medicine schedule.");
        Navigator.push(context, MaterialPageRoute(builder: (_) => const PillScheduleScreen()));
      } else {
        _speak(aiReply);
        setState(() => _statusText = aiReply);
      }

    } catch (e) {
      print("AI ERROR: $e");
      _speak("Connection failed. Please check the screen.");
      if (mounted) {
        showDialog(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text("AI Connection Failed"),
            content: Text("Error: $e\n\nCheck API Key or Internet."),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text("OK"))],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isThinking = false);
    }
  }

  // --- VOICE LOGIC: LISTEN ---
  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) {
          if (val == 'done') setState(() => _isListening = false);
        },
        onError: (val) => setState(() => _statusText = "Tap mic to try again"),
      );

      if (available) {
        setState(() {
          _isListening = true;
          _statusText = "Listening...";
        });
        _speech.listen(onResult: (val) {
          if (val.finalResult) {
            _handleSmartCommand(val.recognizedWords);
          }
        });
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  // --- HELPERS ---
  Future<void> _playMusic() async {
    try {
      if (_isPlayingMusic) {
        await _audioPlayer.stop();
        setState(() => _isPlayingMusic = false);
        _speak("Music stopped.");
      } else {
        _speak("Playing relaxing music.");
        await _audioPlayer.play(UrlSource('https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3'));
        setState(() => _isPlayingMusic = true);
      }
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Music Error: $e")));
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const AuthGate()),
            (route) => false,
      );
    }
  }

  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }

  Widget _buildCard(IconData icon, String title, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: color),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var hour = DateTime.now().hour;
    String timeOfDay = hour < 12 ? "Morning" : (hour < 17 ? "Afternoon" : "Evening");

    return Scaffold(
      appBar: AppBar(
        title: const Text("Memory Companion"),
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout)
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Colors.teal.shade50,
            child: Column(
              children: [
                Text(
                  DateFormat('EEEE, MMMM d').format(DateTime.now()),
                  style: const TextStyle(fontSize: 20, color: Colors.grey),
                ),
                Text(
                  "It is $timeOfDay",
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.teal),
                ),
              ],
            ),
          ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(15.0),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
                children: [
                  // Family Gallery Button
                  _buildCard(Icons.photo_album, "Family", Colors.purple, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FacesGalleryScreen()));
                  }),

                  // Voice Assistant Button
                  _buildCard(Icons.mic, _isListening ? "Listening..." : "Voice Help", Colors.blue, _listen),

                  // Pills Button
                  _buildCard(Icons.medical_services, "My Pills", Colors.green, () {
                    _speak("Checking your pills.");
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PillScheduleScreen()));
                  }),

                  // Music Button
                  _buildCard(
                      _isPlayingMusic ? Icons.stop_circle : Icons.music_note,
                      _isPlayingMusic ? "Stop Music" : "Music",
                      Colors.orange,
                      _playMusic
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Text(
              _statusText,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 18,
                  fontStyle: FontStyle.italic,
                  color: _isThinking ? Colors.blue : Colors.grey
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20.0),
            child: SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.sos, size: 30),
                label: const Text("I AM LOST / EMERGENCY", style: TextStyle(fontSize: 20)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyScreen()));
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}