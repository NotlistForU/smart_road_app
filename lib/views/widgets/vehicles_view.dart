import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';

class VehiclesView extends StatefulWidget {
  const VehiclesView({super.key});

  @override
  State<VehiclesView> createState() => _VehiclesViewState();
}

class _VehiclesViewState extends State<VehiclesView> {
  final _vehicleRepo = sl<VehicleRepository>();

  bool _isLoading = true;
  List<VehicleModel> _vehicles = [];

  @override
  void initState() {
    super.initState();
    _loadVehicles();
    _vehicleRepo.addListener(_onVehiclesUpdated);
  }

  @override
  void dispose() {
    _vehicleRepo.removeListener(_onVehiclesUpdated);
    super.dispose();
  }

  void _onVehiclesUpdated() async {
    final updatedList = await _vehicleRepo.findAll();
    if (mounted) {
      setState(() {
        _vehicles = updatedList;
      });
    }
  }

  Future<void> _loadVehicles() async {
    // 1. Carrega do SQLite local imediatamente (sem esperar a API!)
    final localList = await _vehicleRepo.findAll();
    if (mounted) {
      setState(() {
        _vehicles = localList;
        _isLoading = false;
      });
    }
    // 2. Sincroniza com a API em segundo plano e atualiza se houver novidade
    _vehicleRepo.syncVehicles().then((_) async {
      final updatedList = await _vehicleRepo.findAll();
      if (mounted) {
        setState(() {
          _vehicles = updatedList;
        });
      }
    });
  }

  Future<void> _goToAddVehicle() async {
    await context.push('/add-vehicle');
    _loadVehicles();
  }

  Future<void> _confirmDeleteVehicle(VehicleModel vehicle) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: const Text(
          "Excluir Veículo",
          style: TextStyle(color: AppTheme.textLight),
        ),
        content: Text(
          "Tem certeza que deseja excluir o veículo ${vehicle.displayName}?",
          style: const TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              "EXCLUIR",
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && vehicle.id != null) {
      setState(() {
        _vehicles.removeWhere((v) => v.id == vehicle.id);
      });
      await _vehicleRepo.delete(vehicle.id!);
      final list = await _vehicleRepo.findAll();
      if (mounted) {
        setState(() {
          _vehicles = list;
        });
      }
    }
  }

  Future<void> _renameVehicle(VehicleModel vehicle) async {
    final controller = TextEditingController(
      text: vehicle.vehicleNickName ?? '',
    );
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apelido do veículo'),
        content: TextField(
          controller: controller,
          maxLength: 30,
          decoration: InputDecoration(hintText: vehicle.fullName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (newName == null) return; // cancelou

    // copyWith não limpa campo com null, então usamos '' para "sem apelido"
    await _vehicleRepo.rename(vehicle, newName);
    _loadVehicles();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.accentPrimary),
      );
    }

    if (_vehicles.isEmpty) {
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
              onPressed: _goToAddVehicle,
              icon: const Icon(Icons.add),
              label: const Text("CADASTRAR VEÍCULO"),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _goToAddVehicle,
              icon: const Icon(Icons.add),
              label: const Text("NOVO VEÍCULO"),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: _vehicles.length,
            itemBuilder: (context, index) {
              final vehicle = _vehicles[index];
              return Card(
                color: AppTheme.surfaceDark,
                margin: const EdgeInsets.only(bottom: 16.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppTheme.backgroundDark,
                            child: Icon(
                              Icons.directions_car,
                              color: AppTheme.accentPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              vehicle.displayName,
                                              softWrap: true,
                                              style: const TextStyle(
                                                color: AppTheme.textLight,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 18,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () =>
                                                _renameVehicle(vehicle),
                                            icon:
                                                const Icon(
                                                      Icons.edit_outlined,
                                                      color: AppTheme
                                                          .accentPrimary,
                                                    )
                                                    .animate(
                                                      onPlay: (controller) =>
                                                          controller.repeat(),
                                                    )
                                                    .shimmer(
                                                      duration: 1500.ms,
                                                      delay: 1000.ms,
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.9,
                                                          ),
                                                    ),
                                            tooltip: "Apelido do veículo",
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      vehicle.synced
                                          ? Icons.cloud_done
                                          : Icons.cloud_off,
                                      color: vehicle.synced
                                          ? Colors.greenAccent
                                          : Colors.grey,
                                      size: 20,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Ano: ${vehicle.modelYear ?? '-'}\nTipo: ${vehicle.vehicleType} • ${vehicle.mileage.toPtBr(0)} km",
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                await context.push('/supplies', extra: vehicle);
                                _loadVehicles();
                              },
                              icon: const Icon(
                                Icons.local_gas_station,
                                size: 18,
                              ),
                              label: const Text("ABASTECIMENTOS"),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () async {
                              await context.push(
                                '/maintenances',
                                extra: vehicle,
                              );
                              _loadVehicles();
                            },
                            icon: const Icon(
                              Icons.build_outlined,
                              color: AppTheme.accentPrimary,
                            ),
                            tooltip: "Manutenções do veículo",
                          ),
                          IconButton(
                            onPressed: () => _confirmDeleteVehicle(vehicle),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                            ),
                            tooltip: "Excluir veículo",
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
