import 'package:go_router/go_router.dart';
import 'package:smart_road_app/controllers/auth_controller.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/views/register_page.dart';
import 'package:smart_road_app/views/home_page.dart';
import 'package:smart_road_app/views/login_page.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/views/widgets/maintenances_view.dart';
import 'package:smart_road_app/views/widgets/register_maintenance_view.dart';
import 'package:smart_road_app/views/widgets/register_supply_view.dart';
import 'package:smart_road_app/views/widgets/register_vehicles_view.dart';
import 'package:smart_road_app/views/widgets/supplies_view.dart';

final appRouter = GoRouter(
  initialLocation: sl<AuthController>().isAuthenticated ? '/home' : '/login',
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
    GoRoute(
      path: '/supplies',
      builder: (context, state) {
        final vehicle = state.extra as VehicleModel;
        return SuppliesView(vehicle: vehicle);
      },
    ),
    GoRoute(
      path: '/add-supply',
      builder: (context, state) {
        final vehicle = state.extra as VehicleModel;
        return RegisterSupplyView(vehicle: vehicle);
      },
    ),
    GoRoute(
      path: '/maintenances',
      builder: (context, state) {
        final vehicle = state.extra as VehicleModel;
        return MaintenancesView(vehicle: vehicle);
      },
    ),
    GoRoute(
      path: '/add-maintenanceRecord',
      builder: (context, state) {
        final extra = state.extra;
        if (extra is Map<String, dynamic>) {
          return RegisterMaintenanceView(
            vehicle: extra['vehicle'] as VehicleModel,
            initialSchedule: extra['schedule'] as MaintenanceScheduleModel?,
          );
        }
        final vehicle = extra as VehicleModel;
        return RegisterMaintenanceView(vehicle: vehicle);
      },
    ),
  ],
);
