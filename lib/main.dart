import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/traveler/traveler_home_screen.dart';
import 'screens/business/business_dashboard_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Malaysia Travel Planner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B6CA8),
          primary: const Color(0xFF1B6CA8),
          secondary: const Color(0xFF27AE60),
        ),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        // Fetch user document to read role
        return FutureBuilder(
          future: authService.getCurrentUserProfile(user.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (profileSnapshot.hasError || !profileSnapshot.hasData) {
              // Fallback if no document found, force sign out
              FirebaseAuth.instance.signOut();
              return const LoginScreen();
            }

            final appUser = profileSnapshot.data!;
            // Set user in provider state
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Provider.of<AuthService>(context, listen: false).setUser(appUser);
            });

            if (appUser.isSuspended) {
              FirebaseAuth.instance.signOut();
              return const Scaffold(
                body: Center(child: Text('Account suspended. Contact support.')),
              );
            }

            if (appUser.role == 'traveler') {
              return const TravelerHomeScreen();
            } else if (appUser.role == 'business_owner') {
              return const BusinessDashboardScreen();
            } else if (appUser.role == 'admin') {
              return const AdminDashboardScreen();
            } else {
              return const LoginScreen();
            }
          },
        );
      },
    );
  }
}
