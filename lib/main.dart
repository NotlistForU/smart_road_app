import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_road_app/core/routing/app_router.dart';
import 'package:smart_road_app/features/auth/bloc/auth_bloc.dart';
import 'package:smart_road_app/features/auth/bloc/auth_event.dart';
import 'core/theme/app_theme.dart';
import 'core/service_locator.dart';
import 'features/vehicles/bloc/vehicle_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Here we initialize the "Brain" (Service Locator) of the application.
  await initDependencies();

  runApp(const SmartRoadApp());
}

class SmartRoadApp extends StatelessWidget {
  const SmartRoadApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    /* 
    The BlocProvider injects the BLoC into the root of the App!
    The "CheckAuthStatus()" function makes the App silently check if the user already has the Token saved on their phone.
    */
    return MultiBlocProvider(
      providers: [
        // Bloc Authentication
        BlocProvider(
          create: (context) => sl<AuthBloc>()..add(CheckAuthStatus()),
        ),
        // Bloc Vehicles
        BlocProvider(create: (context) => sl<VehicleBloc>()),
      ],
      child: MaterialApp.router(
        title: 'SmartRoad',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        routerConfig: appRouter,
      ),
    );
  }
}
