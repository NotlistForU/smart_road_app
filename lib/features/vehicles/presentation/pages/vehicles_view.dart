import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/theme/app_theme.dart';
import 'package:smart_road_app/features/vehicles/bloc/vehicle_bloc.dart';
import 'package:smart_road_app/features/vehicles/bloc/vehicle_event.dart';
import 'package:smart_road_app/features/vehicles/bloc/vehicle_state.dart';

class VehiclesView extends StatefulWidget {
  const VehiclesView({super.key});

  @override
  State<VehiclesView> createState() => _VehiclesViewState();
}

class _VehiclesViewState extends State<VehiclesView> {
  @override
  void initState() {
    super.initState();
    // Assim que o usuário abrir esta aba, nós gritamos pro BLoC buscar os carros!
    context.read<VehicleBloc>().add(LoadVehicles());
  }

  @override
  Widget build(BuildContext context) {
    // O BlocBuilder "re-desenha" a tela automaticamente sempre que o estado muda!
    return BlocBuilder<VehicleBloc, VehicleState>(
      builder: (context, state) {
        // 1. Está buscando no servidor? Mostra a rodinha girando!
        if (state is VehicleLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.accentPrimary),
          );
        }
        // 2. Deu erro de conexão ou CORS? Mostra em vermelho!
        else if (state is VehicleError) {
          return Center(
            child: Text(
              "Erro: ${state.message}",
              style: const TextStyle(color: Colors.red),
            ),
          );
        }
        // 3. Chegou a lista de carros!
        else if (state is VehicleLoaded) {
          final vehicles = state.vehicles;

          // Cenário A: O cara não tem nenhum carro cadastrado.
          if (vehicles.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.directions_car_outlined,
                    size: 80,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Sua garagem está vazia",
                    style: TextStyle(color: Colors.grey, fontSize: 18),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    // Quando a gente criar a página de cadastro, isso aqui vai funcionar!
                    onPressed: () => context.push('/add-vehicle'),
                    icon: const Icon(Icons.add),
                    label: const Text("CADASTRAR VEÍCULO"),
                  ),
                ],
              ),
            );
          }

          // Cenário B: Ele tem carros! Desenhamos uma lista de Cartões Premium!
          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: vehicles.length,
            itemBuilder: (context, index) {
              final vehicle = vehicles[index];
              return Card(
                color: AppTheme.surfaceDark,
                margin: const EdgeInsets.only(bottom: 16.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16.0),
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.backgroundDark,
                    child: Icon(
                      Icons.directions_car,
                      color: AppTheme.accentPrimary,
                    ),
                  ),
                  title: Text(
                    "${vehicle.brandName} ${vehicle.model}",
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      "Placa: ${vehicle.licensePlate} • Ano: ${vehicle.manufactureYear}\nKM Atual: ${vehicle.currentMileage} km",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                ),
              );
            },
          );
        }

        // Estado inicial (fração de segundo antes do OnInit)
        return const SizedBox.shrink();
      },
    );
  }
}
