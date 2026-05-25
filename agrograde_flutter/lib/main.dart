import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/services/ai_service.dart';

// TODO: After running `flutterfire configure`, uncomment this line:
// import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Firebase initialisation ─────────────────────────────────────────────
  // Once you have run `flutterfire configure`, replace with:
  //   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase not yet configured — app will run with mock/local data.
  }

  // ── AI Service initialisation ───────────────────────────────────────────
  // Place your trained model at:  assets/models/fruit_quality.tflite
  await AiService.init();

  runApp(
    const ProviderScope(
      child: AgroGradeApp(),
    ),
  );
}

class AgroGradeApp extends ConsumerWidget {
  const AgroGradeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'AgroGrade',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
