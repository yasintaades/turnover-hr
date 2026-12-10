import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'services/firebase_service.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.instance.initialize();
  runApp(const RetainHrRoot());
}

/// Root widget yang menyediakan [AppState] ke seluruh aplikasi RetainHR.
class RetainHrRoot extends StatefulWidget {
  const RetainHrRoot({super.key});

  @override
  State<RetainHrRoot> createState() => _RetainHrRootState();
}

class _RetainHrRootState extends State<RetainHrRoot> {
  final AppState _appState = AppState();

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      appState: _appState,
      child: Builder(
        builder: (context) {
          final state = AppStateScope.of(context);
          return MaterialApp(
            title: 'RetainHR — HRIS & Prediksi Turnover',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: state.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
