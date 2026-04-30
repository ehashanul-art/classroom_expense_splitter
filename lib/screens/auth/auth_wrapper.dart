import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'login_screen.dart';
import '../home/home_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Get the current user from the StreamProvider we made in main.dart
    // We use context.watch() so this widget rebuilds on auth changes
    final user = context.watch<User?>();

    if (user == null) {
      // If no user, show login
      return const LoginScreen();
    } else {
      // If user is logged in, show the main app screen
      // We pass the user ID here so HomeScreen has it
      return HomeScreen(currentUserId: user.uid);
    }
  }
}
