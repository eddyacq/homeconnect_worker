import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/services/fcm/fcm_service.dart';
import 'firebase_options.dart';
import 'pages/splash_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await FcmService.init();

  runApp(const WorkerApp());
}

class WorkerApp extends StatelessWidget {
  const WorkerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HomeCare Connect — Worker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F6E56), // teal — visually distinct from client app's blue
        ),
        useMaterial3: true,
        fontFamily: 'Inter',
      ),
      home: const SplashPage(),
    );
  }
}