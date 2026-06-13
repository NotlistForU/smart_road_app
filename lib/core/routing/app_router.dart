import 'package:go_router/go_router.dart';
import 'package:smart_road_app/features/auth/presentation/pages/register_page.dart';
import 'package:smart_road_app/features/home/presentation/pages/home_page.dart';
import 'package:smart_road_app/features/vehicles/presentation/pages/register_vehicles_view.dart';
import '../../features/auth/presentation/pages/login_page.dart';

final appRouter = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(
      path: '/login',
      // When the /login command is called, it calls the LoginPage()
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/home',
      // When the /home command is called, it calls HomePage()
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: '/register',
      // When the /register command is called, it calls RegisterPage()
      builder: (context, state) => const RegisterPage(),
    ),
    GoRoute(
      path: '/add-vehicle',
      builder: (context, state) => const RegisterVehiclesView(),
    ),
  ],
);
