import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../auth_service.dart';
import 'account_type_selection_page.dart';
import 'home_page.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _restoreError;

  @override
  void initState() {
    super.initState();
    _navigateToNextScreen();
  }

  Future<void> _navigateToNextScreen() async {
    try {
      final user = await FirebaseAuth.instance.authStateChanges().first;
      if (!mounted) return;

      if (user == null) {
        _showAccountTypeSelection();
        return;
      }

      final authService = AuthService();
      final profile = await authService.getMyProfile();
      if (!mounted) return;

      late final String role;
      late final String name;
      if (profile != null) {
        final roleValue = profile['role'];
        if (roleValue is! String) {
          throw StateError('Your account type is missing from your profile.');
        }
        role = roleValue.toLowerCase();
        if (role != 'parent' && role != 'independent') {
          throw StateError(
            'This account type cannot be restored automatically.',
          );
        }

        final profileName = profile['name'];
        name = profileName is String && profileName.trim().isNotEmpty
            ? profileName.trim()
            : user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : user.email?.split('@').first ?? 'there';
      } else {
        final username = await authService.getCurrentChildUsername();
        if (!mounted) return;
        if (username == null) {
          throw StateError('Your Firebase profile could not be found.');
        }

        role = 'child';
        final displayName = user.displayName?.trim();
        name = displayName == null || displayName.isEmpty
            ? username
            : displayName;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => HomePage(user: user, name: name, role: role),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      debugPrint('Could not restore Firebase sign-in: $error');
      setState(() => _restoreError = error.toString());
    }
  }

  void _showAccountTypeSelection() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const AccountTypeSelectionPage()),
    );
  }

  Future<void> _signOutAndShowLogin() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      _showAccountTypeSelection();
    } catch (error) {
      if (!mounted) return;
      setState(() => _restoreError = 'Could not sign out: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _restoreError;
    if (error != null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Could not restore your sign-in.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(error, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    setState(() => _restoreError = null);
                    _navigateToNextScreen();
                  },
                  child: const Text('Try again'),
                ),
                TextButton(
                  onPressed: _signOutAndShowLogin,
                  child: const Text('Sign out and go to login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/logo.png',
              width: 220,
              height: 220,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.notifications_active_rounded,
                  size: 100,
                  color: Theme.of(context).colorScheme.primary,
                );
              },
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(color: Color(0xFF4B83EB)),
          ],
        ),
      ),
    );
  }
}
