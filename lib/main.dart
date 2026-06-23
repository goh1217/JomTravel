import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'providers/map_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/traveler/traveler_shell.dart';
import 'screens/business/business_dashboard_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  // Enable latest Android Maps renderer (recommended over legacy renderer)
  final mapsImpl = GoogleMapsFlutterPlatform.instance;
  if (mapsImpl is GoogleMapsFlutterAndroid) {
    mapsImpl.useAndroidViewSurface = true;
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => MapProvider()),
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

        // Single gatekeeper: resolve deleted / suspended / missing / ok once.
        return FutureBuilder<AccessResult>(
          future: authService.resolveAccess(user.uid),
          builder: (context, accessSnap) {
            if (accessSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (accessSnap.hasError || !accessSnap.hasData) {
              return const _AccountBlockedScreen(
                message:
                    "We couldn't verify your account.\nCheck your connection and try again.",
              );
            }

            final access = accessSnap.data!;
            switch (access.status) {
              case AccessStatus.deleted:
                return const _AccountBlockedScreen(
                  message:
                      'This account has been removed by an administrator.',
                );
              case AccessStatus.missing:
                return const _AccountBlockedScreen(
                  message:
                      'This account is no longer available.\nIf this is unexpected, contact support.',
                );
              case AccessStatus.suspended:
                return const _AccountBlockedScreen(
                  message:
                      'Your account has been suspended.\nPlease contact support.',
                );
              case AccessStatus.ok:
                break;
            }

            final appUser = access.user!;
            // Set user in provider state
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Provider.of<AuthService>(context, listen: false).setUser(appUser);
            });

            if (appUser.role == 'traveler') {
              return const TravelerShell();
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

/// Shown when an already-signed-in user is blocked (e.g. suspended). Stays put
/// until the user chooses to leave — no auto sign-out, so the message can't
/// flash past. The button signs out and returns to login.
class _AccountBlockedScreen extends StatelessWidget {
  final String message;
  const _AccountBlockedScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.block_rounded,
                  size: 40,
                  color: Color(0xFFDC2626),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Access denied',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0B1F1E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFF6B7B7A),
                ),
              ),
              const SizedBox(height: 28),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F3D3A),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => FirebaseAuth.instance.signOut(),
                child: const Text('Back to login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
