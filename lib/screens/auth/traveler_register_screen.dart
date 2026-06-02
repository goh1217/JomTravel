import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_error_messages.dart';
import '../../services/auth_service.dart';
import '../traveler/traveler_home_screen.dart';
import 'login_screen.dart';

class TravelerRegisterScreen extends StatefulWidget {
  const TravelerRegisterScreen({super.key});

  @override
  State<TravelerRegisterScreen> createState() => _TravelerRegisterScreenState();
}

class _TravelerRegisterScreenState extends State<TravelerRegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedDiet = 'None';
  String _selectedNationality = 'Malaysian';
  bool _isLoading = false;

  final List<String> _dietaryPreferences = [
    'None',
    'Halal',
    'Vegan',
    'Vegetarian',
  ];

  final List<String> _nationalities = [
    'Malaysian',
    'Indonesian',
    'Singaporean',
    'Thai',
    'Chinese',
    'Indian',
    'British',
    'American',
    'Australian',
    'Japanese',
    'Korean',
    'Filipino',
    'Vietnamese',
    'Bangladeshi',
    'Pakistani',
    'Arab',
    'French',
    'German',
    'Dutch',
    'Other',
  ];

  bool _isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  }

  Future<void> _handleRegister() async {
    // Validation
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _confirmPasswordController.text.isEmpty) {
      _showSnackBar('All fields are required');
      return;
    }

    if (!_isValidEmail(_emailController.text)) {
      _showSnackBar('Please enter a valid email');
      return;
    }

    if (_passwordController.text.length < 6) {
      _showSnackBar('Password must be at least 6 characters');
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnackBar('Passwords do not match');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.registerTraveler(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        nationality: _selectedNationality,
        dietaryPreference: _selectedDiet,
      );

      if (mounted) {
        _showSnackBar('Registration successful!');
        // Wait a moment for Provider to update
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const TravelerHomeScreen()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) _showSnackBar(authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register as Traveler')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _nationalities.contains(_selectedNationality)
                    ? _selectedNationality
                    : _nationalities.first,
                onChanged: (value) {
                  setState(() => _selectedNationality = value!);
                },
                items: _nationalities
                    .map(
                      (nat) => DropdownMenuItem<String>(
                        value: nat,
                        child: Text(nat),
                      ),
                    )
                    .toList(),
                decoration: InputDecoration(
                  labelText: 'Nationality',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.public),
                ),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _dietaryPreferences.contains(_selectedDiet)
                    ? _selectedDiet
                    : _dietaryPreferences.first,
                onChanged: (value) {
                  setState(() => _selectedDiet = value!);
                },
                items: _dietaryPreferences
                    .map(
                      (diet) => DropdownMenuItem<String>(
                        value: diet,
                        child: Text(diet),
                      ),
                    )
                    .toList(),
                decoration: InputDecoration(
                  labelText: 'Dietary Preference',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.restaurant),
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleRegister,
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Register'),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Already have an account?"),
                  TextButton(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                    child: const Text('Log in'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
