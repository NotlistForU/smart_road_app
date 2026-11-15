import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/views/widgets/profile_view.dart';
import 'package:smart_road_app/views/widgets/public_dashboard_view.dart';
import 'package:smart_road_app/views/widgets/vehicles_view.dart';
import 'widgets/dashboard_view.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0; // Controla qual aba está selecionada

  final List<Widget> _pages = [
    const DashboardView(),
    const VehiclesView(),
    const PublicDashboardView(),
    const ProfileView(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset('assets/images/smartroad_logotipo.png'),
        ),
        title: const Text("SmartRoad"),
      ),
      body: _pages[_currentIndex],
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index; // Troca a tela ao clicar!
          });
        },
        backgroundColor: AppTheme.backgroundDark,
        selectedItemColor: AppTheme.accentPrimary, // Laranja quando selecionado
        unselectedItemColor: Colors.grey, // Cinza quando inativo
        type:
            BottomNavigationBarType.fixed, // Impede a barra de ficar "dançando"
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
            label: "Público",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Perfil"),
        ],
      ),
    );
  }
}
