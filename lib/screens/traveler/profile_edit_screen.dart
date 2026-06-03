import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late TextEditingController _nameController;
  String _selectedNationality = 'Malaysian';
  String _selectedDiet = 'None';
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

  @override
  void initState() {
    super.initState();
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;

    _nameController = TextEditingController(text: user?.name ?? '');
    _selectedNationality = user?.nationality ?? 'Malaysian';
    final rawDiet = user?.dietaryPreference ?? 'None';
    _selectedDiet = rawDiet == 'No Restrictions'
        ? 'None'
        : (_dietaryPreferences.contains(rawDiet) ? rawDiet : 'None');
  }

  Future<void> _handleSave() async {
    if (_nameController.text.isEmpty) {
      _showSnackBar('Name cannot be empty');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.updateTravelerProfile(
        _nameController.text,
        _selectedNationality,
        _selectedDiet,
      );

      if (mounted) {
        _showSnackBar('Profile updated successfully!');
      }
    } catch (e) {
      if (mounted) _showSnackBar('Error updating profile: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('User not found')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Your Information',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),

              // Name Field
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

              // Email Field (disabled)
              TextField(
                enabled: false,
                controller: TextEditingController(text: user.email),
                decoration: InputDecoration(
                  labelText: 'Email (Cannot be changed)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.email),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(
                      color: Colors.grey,
                      width: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Nationality Dropdown
              DropdownButtonFormField<String>(
                initialValue: _nationalities.contains(_selectedNationality)
                    ? _selectedNationality
                    : 'Malaysian',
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

              // Dietary Preference Dropdown
              DropdownButtonFormField<String>(
                initialValue: _dietaryPreferences.contains(_selectedDiet)
                    ? _selectedDiet
                    : 'None',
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
              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSave,
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save Changes'),
                ),
              ),
              const SizedBox(height: 12),

              // Logout Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: _handleLogout,
                  child: const Text('Log Out'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
