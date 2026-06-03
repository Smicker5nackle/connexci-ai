import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:connexci_ai/core/theme.dart';
import 'package:connexci_ai/core/services/auth_service.dart';
import 'package:connexci_ai/screens/auth/login_screen.dart';
import 'package:connexci_ai/screens/hub/hub_screen.dart';

void main() async {
  // CRITICAL FIREBASE SETUP: Ensure widgets binding and Firebase core are initialized
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: const ConnexciAIApp(),
    ),
  );
}

class ConnexciAIApp extends StatelessWidget {
  const ConnexciAIApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Connexci AI',
      debugShowCheckedModeBanner: false,
      theme: ConnexciAITheme.darkTheme,
      home: const AuthenticationWrapper(),
    );
  }
}

// Determines if user is logged in or needs to authenticate
class AuthenticationWrapper extends StatelessWidget {
  const AuthenticationWrapper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    if (authService.isAuthenticated) {
      return const HubScreen();
    } else {
      return const LoginScreen();
    }
  }
}
