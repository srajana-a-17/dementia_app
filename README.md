# Memory Companion - AI-Powered Dementia Care App

Memory Companion is a dual-interface mobile application built with Flutter, designed to assist individuals with dementia and their caregivers. It leverages Generative AI (Google Gemini), Real-time Database (Firebase), and device hardware (GPS, Camera, Microphone) to provide safety, memory reinforcement, and daily assistance.

# 🌟 Key Features

## 🧑‍🦳 Patient Mode (The Companion)

Voice Assistant: A conversational AI that understands natural language (powered by Google Gemini).

Answers context-aware questions like "Who is my son?" or "What do I do now?" based on stored data.

Reality Orientation Clock: Displays time of day (Morning/Afternoon/Evening) to reduce confusion.

Faces Gallery: A visual album of family members with names and relationships to aid memory.

Pill Schedule: Simple checklist for daily medications.

Emergency SOS: Single-tap distress button that sends GPS location to the caregiver and initiates a phone call.

Relaxation Music: Built-in soothing music player.

## 👩‍⚕ Caregiver Mode (The Admin)

Family Management: Upload photos and details of family members (updates Patient's gallery instantly).

Reminder Setup: Schedule medications and daily tasks for the patient.

Emergency Settings: Configure the dedicated emergency phone number.

Live Monitoring: View real-time logs of the patient's activities and GPS location during SOS events.

Map Integration: Open patient's GPS coordinates directly in Google Maps.

# 🛠 Tech Stack

Frontend: Flutter (Dart)

Backend: Firebase (Authentication, Firestore Database)

AI Intelligence: Google Gemini 1.5 Flash (via Direct HTTP REST API)

Text-to-Speech: flutter_tts

Speech-to-Text: speech_to_text

Location: geolocator

Local Storage: shared_preferences (For persisting user roles)

Media: audioplayers, image_picker
