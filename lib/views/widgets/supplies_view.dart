import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/supply_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/supply_repository.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';

class SuppliesView extends StatefulWidget {
  final VehicleModel vehicle;

  const SuppliesView({super.key, required this.vehicle});

  @override
  State<SuppliesView> createState() => _SuppliesViewState();
}

class _SuppliesViewState extends State<SuppliesView> {
  final _supplyRepo = sl<SupplyRepository>();
  final _vehicleRepo = sl<VehicleRepository>();
  late VehicleModel _vehicle;

  bool _isLoading = true;
  List<SupplyModel> _supplies = [];

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
    _loadSupplies();
    _supplyRepo.addListener(_onSuppliesUpdated);
  }

  @override
  void dispose() {
    _supplyRepo.removeListener(_onSuppliesUpdated);
    super.dispose();
  }

  void _onSuppliesUpdated() async {
    if (_vehicle.id == null) return;
    final updatedList = await _supplyRepo.findAllByVehicleId(_vehicle.id!);
    if (mounted) {
      setState(() {
        _supplies = updatedList;
      });
    }
  }

  Future<void> _loadSupplies({bool sync = true}) async {
    final localList = await _supplyRepo.findAllByVehicleId(_vehicle.id!);
    if (mounted) {
      setState(() {
        _supplies = localList;
        _isLoading = false;
      });
    }
    //Sincroniza em segundo plano sem travar a tela
    if (sync) {
      _supplyRepo.syncSuppliesForVehicle(_vehicle).then((_) async {
        final updatedList = await _supplyRepo.findAllByVehicleId(_vehicle.id!);
        if (mounted) {
          setState(() {
            _supplies = updatedList;
          });
        }
      });
    }
  }

  Future<void> _goToRegisterSupply() async {
    await context.push('/add-supply', extra: _vehicle);
    final fresh = await _vehicleRepo.findById(_vehicle.id!);
    if (fresh != null && mounted) {
      setState(() => _vehicle = fresh);
    }
    _loadSupplies(sync: _supplyRepo.isUserLoggedIn);
  }

  Future<void> _deleteSupply(int supplyId) async {
    setState(() {
      _supplies.removeWhere((s) => s.id == supplyId);
    });
    await _supplyRepo.delete(supplyId);
    _loadSupplies(sync: false);
  }

  void _showMjInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: const Text(
          'O que é km/MJ?',
          style: TextStyle(color: AppTheme.textLight),
        ),
        content: const Text(
          'MJ (megajoule) é uma unidade de energia. Como o híbrido plug-in '
          'usa combustível E eletricidade, não dá para comparar só em km/L '
          'ou km/kWh.\n\n'
          'Convertemos tudo para energia:\n'
          '• 1 litro de combustível ≈ 28,99 MJ\n'
          '• 1 kWh de eletricidade = 3,6 MJ\n\n'
          'km/MJ = quantos km você rodou para cada MJ de energia gasta '
          '(combustível + eletricidade). Quanto MAIOR, mais eficiente.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  String _formatSupplyTitle(SupplyModel supply) {
    final parts = <String>[];
    if (supply.liters != null && supply.liters! > 0) {
      parts.add('${supply.liters!.toPtBr(1)} L • ${supply.fuelTypeString}');
    }
    if (supply.kwh != null && supply.kwh! > 0) {
      parts.add('${supply.kwh!.toPtBr(1)} kWh');
    }
    return parts.isEmpty ? 'Abastecimento' : parts.join(' + ');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_gas_station,
                color: AppTheme.accentPrimary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _vehicle.displayName,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.accentPrimary),
              )
            : _supplies.isEmpty
            ? AppTheme.buildEmptyState(
                icon: Icons.local_gas_station_outlined,
                message: "Nenhum abastecimento registrado",
                buttonLabel: "REGISTRAR ABASTECIMENTO",
                onPressed: _goToRegisterSupply,
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: _supplies.length,
                      itemBuilder: (context, index) {
                        final supply = _supplies[index];
                        final effLabel = formatEfficiencyLabel(
                          vehicleType: _vehicle.vehicleType,
                          kmPerLiter: supply.kmPerLiter,
                          kmPerKwh: supply.kmPerKwh,
                          kmPerMj: supply.kmPerMj,
                        );
                        return Card(
                          color: AppTheme.surfaceDark,
                          margin: const EdgeInsets.only(bottom: 12.0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: AppTheme.backgroundDark,
                              child: Icon(
                                Icons.local_gas_station,
                                color: AppTheme.accentPrimary,
                              ),
                            ),
                            title: Text(
                              _formatSupplyTitle(supply),
                              style: const TextStyle(
                                color: AppTheme.textLight,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "${formatDatePtBr(supply.supplyDate)} • R\$ ${supply.totalCost.toPtBr(2)} • Rodou: ${supply.kilometersTraveled.toPtBr(0)} km",
                                  style: const TextStyle(color: Colors.grey),
                                ),
                                if (effLabel != null)
                                  Row(
                                    children: [
                                      Text(
                                        effLabel,
                                        style: const TextStyle(
                                          color: Colors.greenAccent,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (_vehicle.vehicleType ==
                                          'PLUGIN_HYBRID')
                                        InkWell(
                                          onTap: _showMjInfo,
                                          child: const Padding(
                                            padding: EdgeInsets.all(6),
                                            child: Icon(
                                              Icons.help_outline,
                                              size: 18,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                            trailing: AppTheme.buildSyncDeleteActions(
                              synced: supply.synced,
                              onDelete: () => _deleteSupply(supply.id!),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  AppTheme.buildBottomButton(
                    label: 'NOVO ABASTECIMENTO',
                    onPressed: _goToRegisterSupply,
                  ),
                ],
              ),
      ),
    );
  }
}
