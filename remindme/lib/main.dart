import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app_theme.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppThemeSettings.load();

  Object? firebaseInitializationError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    firebaseInitializationError = error;
    debugPrint('Firebase initialization failed: $error');
  }

  runApp(MyApp(firebaseInitializationError: firebaseInitializationError));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.firebaseInitializationError});

  final Object? firebaseInitializationError;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppPalette>(
      valueListenable: AppThemeSettings.selectedPalette,
      builder: (context, palette, _) => MaterialApp(
        title: 'RemindMe',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: palette.seedColor),
          useMaterial3: true,
        ),
        builder: (context, child) => LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 500) return child!;

            return ColoredBox(
              color: const Color(0xFFE4E5EE),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Container(
                      width: 390,
                      height: 844,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(36),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            size: const Size(374, 828),
                            padding: EdgeInsets.zero,
                            viewPadding: EdgeInsets.zero,
                            viewInsets: EdgeInsets.zero,
                          ),
                          child: child!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        home: firebaseInitializationError == null
            ? const SplashScreen()
            : _FirebaseSetupErrorPage(
                error: firebaseInitializationError.toString(),
              ),
      ),
    );
  }
}

class _FirebaseSetupErrorPage extends StatelessWidget {
  const _FirebaseSetupErrorPage({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Firebase is not configured for this platform.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(error, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
