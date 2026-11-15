import 'package:flutter/material.dart';
import 'package:smart_road_app/controllers/auth_controller.dart';
import 'package:smart_road_app/core/app_router.dart';
import 'core/app_theme.dart';
import 'data/service_locator.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Here we initialize the "Brain" (Service Locator) of the application.
  await initDependencies();

  // Initialize authentication status silently.
  sl<AuthController>().checkAuthStatus();

  runApp(const SmartRoadApp());
}

class SmartRoadApp extends StatelessWidget {
  const SmartRoadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Smart Road',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );
  }
}
