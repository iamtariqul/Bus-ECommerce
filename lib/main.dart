import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:task_manger/app.dart';
import 'package:flutter_styled_toast/flutter_styled_toast.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Initialize Firebase with platform-specific options
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: "AIzaSyDHj0ktNTdbbsD50c4tdmlwcq5I6r2tW9g",
        appId: "1:162895117490:android:5373bb9c43458f8473ddab",
        messagingSenderId: "162895117490",
        projectId: "cardoctordiu",
        storageBucket: "cardoctordiu.firebasestorage.app",
      ),
    );
    debugPrint('Firebase initialized successfully');
  } catch (e) {
    debugPrint('Error initializing Firebase: $e');
  }
  
  runApp(const TaskManagerApp());
}
