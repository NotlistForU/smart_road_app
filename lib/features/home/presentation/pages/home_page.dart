import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/theme/app_theme.dart';
import 'package:smart_road_app/features/vehicles/presentation/pages/vehicles_view.dart';

import '../../../auth/bloc/auth_bloc.dart';
import '../../../auth/bloc/auth_event.dart';
import '../../../auth/bloc/auth_state.dart';
import '../widgets/dashboard_view.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0; // Vai controlar qual aba está selecionada

  // 1. Aqui criamos a lista de "Sub-telas" que vão aparecer quando clicarmos na barra inferior
  final List<Widget> _pages = [
    const DashboardView(),
    const VehiclesView(),
    const Center(
      child: Text(
        "Relatórios",
        style: TextStyle(color: Colors.white, fontSize: 24),
      ),
    ),
    const Center(
      child: Text(
        "Perfil / Ajustes",
        style: TextStyle(color: Colors.white, fontSize: 24),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Unauthenticated) {
          context.go('/login');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Image.asset('assets/images/smartroad_logotipo.png'),
          ),
          title: const Text("SmartRoad"),
          actions: [
            IconButton(
              icon: const Icon(Icons.exit_to_app),
              onPressed: () {
                context.read<AuthBloc>().add(LogoutRequested());
              },
            ),
          ],
        ),
        // 2. O corpo da tela muda dependendo do Index selecionado
        body: _pages[_currentIndex],
        floatingActionButton: SizedBox(
          height: 60,
          width: 60,
          child: FloatingActionButton(
            onPressed: () {
              print("Abrir câmera");
            },
            backgroundColor: AppTheme.accentPrimary,
            elevation: 3,
            shape: const CircleBorder(),
            tooltip: "Abrir a câmera",
            child: const Icon(
              Icons.camera_alt,
              color: AppTheme.textLight,
              size: 38,
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

        // 3. A nossa Barra Inferior "Premium"
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index; // Troca a tela ao clicar!
            });
          },
          backgroundColor: AppTheme.backgroundDark,
          selectedItemColor:
              AppTheme.accentPrimary, // Laranja quando selecionado
          unselectedItemColor: Colors.grey, // Cinza quando inativo
          type: BottomNavigationBarType
              .fixed, // Impede a barra de ficar "dançando"
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: "Dashboard",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.directions_car),
              label: "Veículos",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: "Relatórios",
            ),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: "Perfil"),
          ],
        ),
      ),
    );
  }
}
