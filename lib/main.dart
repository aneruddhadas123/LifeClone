
import 'package:aclhacks/dashboard.dart';

import 'package:aclhacks/signin.dart';
import 'package:aclhacks/signup.dart';
import 'package:aclhacks/start.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized(); 
  await Firebase.initializeApp(); 
 
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

  

    return MaterialApp(
      debugShowCheckedModeBanner: false,
  
      

     

      home: const WelcomeScreen(),
      routes: {
        // Add routes if needed here.
        
       //  '/forgot-password': (context) => const ForgotPasswordScreen(),
      },
    );
  }
}