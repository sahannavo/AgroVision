import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/firebase/firebase_bootstrap.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Global crash protection for Flutter framework errors (Widget build errors)
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('[AgroVision Global FlutterError] ${details.exceptionAsString()}');
  };

  // 2. Global crash protection for unhandled asynchronous Dart exceptions
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('[AgroVision Global AsyncError] $error\n$stack');
    return true; // Mark as handled so the OS runtime does not terminate the app
  };

  // 3. Graceful fallback widget instead of the harsh red error box
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: Colors.white,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.spa_rounded,
                color: Color(0xFF1B5E20),
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'AgroVision System Notice',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E3E28),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'A temporary view error occurred. The application remains running safely.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  // Safely reload UI
                  runApp(const ProviderScope(child: AgroVisionApp()));
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh View'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B5E20),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  };

  // Always initialise live Firebase backend and services
  try {
    await firebaseBootstrap();
  } catch (e, st) {
    debugPrint('[Firebase] Bootstrap error: $e\n$st');
  }

  runApp(const ProviderScope(child: AgroVisionApp()));
}
