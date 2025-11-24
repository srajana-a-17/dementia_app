import 'dart:convert'; // Required to convert text back to image
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FacesGalleryScreen extends StatelessWidget {
  const FacesGalleryScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
          title: const Text("My Family"),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('faces')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "No photos added yet.",
                style: TextStyle(fontSize: 20, color: Colors.grey),
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(10),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.8
            ),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;

              // Convert Base64 String back to Image Widget
              Widget imageWidget;
              if (data['imageBase64'] != null && data['imageBase64'].toString().isNotEmpty) {
                try {
                  // Decode the text back to bytes
                  imageWidget = Image.memory(
                    base64Decode(data['imageBase64']),
                    fit: BoxFit.cover,
                    width: double.infinity,
                  );
                } catch (e) {
                  imageWidget = Container(
                      color: Colors.grey[200],
                      child: const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey))
                  );
                }
              } else {
                imageWidget = Container(
                    color: Colors.grey[200],
                    child: const Center(child: Icon(Icons.person, size: 60, color: Colors.teal))
                );
              }

              return Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Column(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                        child: imageWidget,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        children: [
                          Text(
                            data['name'] ?? '',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            data['relation'] ?? '',
                            style: const TextStyle(color: Colors.grey, fontSize: 16),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}