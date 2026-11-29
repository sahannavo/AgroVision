import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/firebase/firebase_bootstrap.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Always initialise live Firebase backend and services
  try {
    await firebaseBootstrap();
  } catch (e, st) {
    debugPrint('[Firebase] Bootstrap error: $e\n$st');
  }

  runApp(const ProviderScope(child: AgroVisionApp()));
}
