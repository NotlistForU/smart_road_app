import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/supply_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/supply_repository.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/views/widgets/supply_card.dart';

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

  double get _totalCost => _supplies.fold(0.0, (acc, s) => acc + s.totalCost);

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
                  Container(
                    margin: const EdgeInsets.all(16.0),
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total em Abastecimentos',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'R\$ ${_totalCost.toPtBr(2)}',
                              style: const TextStyle(
                                color: Colors.greenAccent,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${_supplies.length} registro(s)',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                              onPressed: () => context.push(
                                '/personal-dashboard/supplies',
                                extra: _vehicle,
                              ),
                              child: const Text('Dashboard'),
                            )
                            .animate(
                              onPlay: (controller) => controller.repeat(),
                            )
                            .shimmer(
                              duration: 1500.ms,
                              delay: 1000.ms,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
                      itemCount: _supplies.length,
                      itemBuilder: (context, index) {
                        final supply = _supplies[index];
                        return SupplyCard(
                          supply: supply,
                          vehicleType: _vehicle.vehicleType,
                          onDelete: () => _deleteSupply(supply.id!),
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
