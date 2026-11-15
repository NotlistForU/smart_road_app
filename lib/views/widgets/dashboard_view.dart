import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';
import 'package:smart_road_app/data/models/supply_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/auth_repository.dart';
import 'package:smart_road_app/data/repositories/maintenance_repository.dart';
import 'package:smart_road_app/data/repositories/supply_repository.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/data/services/public_dashboard_service.dart';
import 'package:smart_road_app/views/widgets/supply_bar_chart.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final _vehicleRepo = sl<VehicleRepository>();
  final _supplyRepo = sl<SupplyRepository>();
  final _maintenanceRepo = sl<MaintenanceRepository>();
  final _authRepo = sl<AuthRepository>();
  final _publicDashboardService = sl<PublicDashboardService>();
  final Map<int, bool> _showCostByVehicle = {};

  bool _isLoading = true;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  double _totalMaintenanceSpent = 0;
  double _totalSpent = 0;
  double _totalLiters = 0;
  double _totalKwh = 0;
  double _totalKm = 0;

  Map<int, List<MaintenanceScheduleModel>> _schedulesByVehicle = {};
  Map<int, List<PublicMaintenanceModel>> _publicMaintenancesByVersion = {};
  List<VehicleModel> _vehicles = [];
  Map<int, List<SupplyModel>> _monthlySuppliesByVehicle = {};
  Map<int, List<MaintenanceModel>> _allMaintenancesByVehicle = {};

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  void _changeMonth(int offset) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + offset,
      );
    });
    _loadDashboardData();
  }

  Future<void> _loadLocalData() async {
    final vehicles = await _vehicleRepo.findAll();
    double spent = 0;
    double maintenanceSpent = 0;
    double liters = 0;
    double kwh = 0;
    double km = 0;
    final Map<int, List<SupplyModel>> suppliesMap = {};
    final Map<int, List<MaintenanceModel>> maintenancesMap = {};
    final Map<int, List<MaintenanceScheduleModel>> schedulesMap = {};

    for (final vehicle in vehicles) {
      if (vehicle.id == null) continue;
      final allSupplies = await _supplyRepo.findAllByVehicleId(vehicle.id!);
      final monthSupplies = allSupplies.where((s) {
        return s.supplyDate.year == _selectedMonth.year &&
            s.supplyDate.month == _selectedMonth.month;
      }).toList();

      suppliesMap[vehicle.id!] = monthSupplies;
      for (final supply in monthSupplies) {
        spent += supply.totalCost;
        liters += (supply.liters ?? 0.0);
        kwh += (supply.kwh ?? 0.0);
        km += supply.kilometersTraveled;
      }

      final allMaintenances = await _maintenanceRepo.findAllByVehicleId(
        vehicle.id!,
      );
      maintenancesMap[vehicle.id!] = allMaintenances;
      final schedules = await _maintenanceRepo.findSchedulesByVehicleId(
        vehicle.id!,
      );
      schedulesMap[vehicle.id!] = schedules
          .where((s) => s.status == MaintenanceScheduleStatus.pending)
          .toList();

      for (final m in allMaintenances) {
        if (m.maintenanceDate.year == _selectedMonth.year &&
            m.maintenanceDate.month == _selectedMonth.month) {
          maintenanceSpent += m.price;
        }
      }
    }

    if (mounted) {
      setState(() {
        _vehicles = vehicles;
        _monthlySuppliesByVehicle = suppliesMap;
        _allMaintenancesByVehicle = maintenancesMap;
        _schedulesByVehicle = schedulesMap;
        _totalSpent = spent;
        _totalMaintenanceSpent = maintenanceSpent;
        _totalLiters = liters;
        _totalKwh = kwh;
        _totalKm = km;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadDashboardData() async {
    try {
      // 1. Carrega tudo do SQLite local imediatamente (libera a tela na hora!)
      await _loadLocalData();
      // 2. Busca métricas públicas das versões dos veículos em segundo plano
      _loadPublicMetricsForVehicles();
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadPublicMetricsForVehicles() async {
    final now = DateTime.now();
    final startDate = DateTime(now.year - 5, 1, 1);
    final versionIds = _vehicles
        .map((v) => v.versionId)
        .whereType<int>()
        .toSet();

    for (final versionId in versionIds) {
      if (_publicMaintenancesByVersion.containsKey(versionId)) continue;
      try {
        final result = await _publicDashboardService
            .getPublicDashboardByVersion(
              versionId: versionId,
              startDate: startDate,
              endDate: now,
            );
        if (mounted) {
          setState(() {
            _publicMaintenancesByVersion[versionId] = result.maintenances;
          });
        }
      } catch (_) {
        // Silencioso se estiver offline
      }
    }
  }

  Widget _buildVehicleScheduleAlert(VehicleModel vehicle) {
    final pending = _schedulesByVehicle[vehicle.id] ?? [];
    if (pending.isEmpty) return const SizedBox.shrink();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final next = pending.first;
    final kmRemaining = next.scheduledOdometer != null
        ? next.scheduledOdometer! - vehicle.mileage
        : null;
    final daysRemaining = next.scheduledDate != null
        ? DateTime(
            next.scheduledDate!.year,
            next.scheduledDate!.month,
            next.scheduledDate!.day,
          ).difference(today).inDays
        : null;

    final isOverdue =
        (kmRemaining != null && kmRemaining <= 0) ||
        (daysRemaining != null && daysRemaining < 0);
    final isApproaching =
        !isOverdue &&
        ((kmRemaining != null && kmRemaining <= 1000) ||
            (daysRemaining != null && daysRemaining <= 30));

    final color = isOverdue
        ? Colors.redAccent
        : (isApproaching ? Colors.amber : AppTheme.accentPrimary);

    final title = isOverdue
        ? '⚠️ Revisão atrasada!'
        : (isApproaching
              ? '🔔 Próxima revisão chegando!'
              : '📅 Próxima revisão agendada');

    final details = <String>[];
    if (next.scheduledOdometer != null) {
      details.add(
        kmRemaining! <= 0
            ? 'Atingiu ${next.scheduledOdometer!.toPtBr(0)} km'
            : 'Faltam ${kmRemaining.toPtBr(0)} km',
      );
    }
    if (next.scheduledDate != null) {
      details.add(
        daysRemaining! < 0
            ? 'Venceu em ${formatDatePtBr(next.scheduledDate!)}'
            : daysRemaining == 0
            ? 'Hoje (${formatDatePtBr(next.scheduledDate!)})'
            : 'Em $daysRemaining dia(s) (${formatDatePtBr(next.scheduledDate!)})',
      );
    }
    if (next.estimatedCost != null) {
      details.add('Custo previsto: R\$ ${next.estimatedCost!.toPtBr(2)}');
    }

    return InkWell(
      onTap: () async {
        await context.push('/maintenances', extra: vehicle);
        _loadDashboardData();
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    details.join(' • '),
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: color),
          ],
        ),
      ),
    );
  }

  double _calculateMedian(List<double> values) {
    if (values.isEmpty) return 0;

    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;

    if (sorted.length.isOdd) {
      return sorted[middle];
    }

    return (sorted[middle - 1] + sorted[middle]) / 2;
  }

  Widget _buildPublicMaintenanceComparison(
    VehicleModel vehicle,
    List<MaintenanceModel> myMaintenances,
  ) {
    if (vehicle.versionId == null || myMaintenances.isEmpty) {
      return const SizedBox.shrink();
    }
    final publicList = _publicMaintenancesByVersion[vehicle.versionId!];
    if (publicList == null || publicList.isEmpty) {
      return const SizedBox.shrink();
    }

    // Mediana do custo total por manutenção (1 valor por manutenção realizada)
    final myCosts = myMaintenances
        .where((m) => m.totalCost > 0)
        .map((m) => m.totalCost)
        .toList();

    final publicCosts = publicList
        .where((p) => p.totalPrice > 0)
        .map((p) => p.totalPrice)
        .toList();

    if (myCosts.isEmpty || publicCosts.isEmpty) {
      return const SizedBox.shrink();
    }

    final myMedian = _calculateMedian(myCosts);
    final publicMedian = _calculateMedian(publicCosts);

    if (publicMedian <= 0) return const SizedBox.shrink();

    final diffPercent = ((myMedian - publicMedian) / publicMedian) * 100;
    final isLower = diffPercent < -5;
    final isHigher = diffPercent > 5;

    final badgeColor = isLower
        ? Colors.greenAccent
        : (isHigher ? Colors.orangeAccent : Colors.lightBlueAccent);

    final statusText = isLower
        ? 'Você gasta ${diffPercent.abs().toPtBr(0)}% MENOS que a mediana dos donos deste veículo'
        : (isHigher
              ? 'Você gasta ${diffPercent.abs().toPtBr(0)}% MAIS que a mediana dos donos deste veículo'
              : 'Seu gasto está NA MEDIANA dos donos deste veículo');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isLower
                    ? Icons.trending_down
                    : (isHigher ? Icons.trending_up : Icons.balance),
                color: badgeColor,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Sua mediana: R\$ ${myMedian.toPtBr(2)}  •  Mediana da comunidade: R\$ ${publicMedian.toPtBr(2)}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.accentPrimary),
      );
    }

    final isLogged = _vehicleRepo.isUserLoggedIn;
    final avgGeneralCostPerKm = _totalKm > 0 ? (_totalSpent / _totalKm) : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "Olá, ${_authRepo.user.name.toUpperCase()}! 👋",
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                  ),
                ),
              ),
              Chip(
                backgroundColor: AppTheme.surfaceDark,
                avatar: Icon(
                  isLogged ? Icons.cloud_done : Icons.cloud_off,
                  color: isLogged ? Colors.greenAccent : Colors.grey,
                  size: 18,
                ),
                label: Text(
                  isLogged ? "Conta conectada" : "Modo visitante",
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Seletor de Mês
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: AppTheme.buildPeriodNavigationRow(
              label: monthLabel(_selectedMonth),
              onPrev: () => _changeMonth(-1),
              onNext: () => _changeMonth(1),
            ),
          ),
          const SizedBox(height: 16),

          // Card de Resumo Mensal Geral
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.accentPrimary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      color: AppTheme.accentPrimary,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        "Total no Mês",
                        style: TextStyle(color: Colors.grey, fontSize: 15),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      "R\$ ${avgGeneralCostPerKm.toPtBr(2)}/km",
                      style: const TextStyle(
                        color: AppTheme.accentPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  "R\$ ${(_totalSpent + _totalMaintenanceSpent).toPtBr(2)}",
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Abastecimentos: R\$ ${_totalSpent.toPtBr(2)}  •  Manutenções: R\$ ${_totalMaintenanceSpent.toPtBr(2)}",
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_gas_station,
                          color: Colors.grey,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "${_totalLiters.toPtBr(1)} L",
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                    if (_totalKwh > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bolt, color: Colors.grey, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            "${_totalKwh.toPtBr(1)} kWh",
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.route, color: Colors.grey, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          "${_totalKm.toPtBr(0)} km",
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.directions_car,
                          color: Colors.grey,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "${_vehicles.length} Veículos",
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Dashboards individuais por veículo
          const Text(
            "Desempenho por Veículo",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 12),
          if (_vehicles.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Text(
                "Nenhum veículo cadastrado ainda.",
                style: TextStyle(color: Colors.grey),
              ),
            )
          else
            ..._vehicles.map((v) {
              final supplies = _monthlySuppliesByVehicle[v.id] ?? [];
              final maintenances = _allMaintenancesByVehicle[v.id] ?? [];
              return _buildVehicleDashboardCard(v, supplies, maintenances);
            }),

          const SizedBox(height: 16),
          const Text(
            "Ações Rápidas",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.2,
            children: [
              _buildActionCard(
                Icons.add_circle,
                "Add Veículo",
                Colors.greenAccent,
                () async {
                  await context.push('/add-vehicle');
                  _loadDashboardData();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(
    IconData icon,
    String title,
    Color iconColor,
    VoidCallback onTap,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 40, color: iconColor),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVehicleDashboardCard(
    VehicleModel vehicle,
    List<SupplyModel> supplies,
    List<MaintenanceModel> allMaintenances,
  ) {
    double spent = 0;
    double km = 0;
    double totalLiters = 0;
    double totalKwh = 0;
    double totalMj = 0;

    for (final s in supplies) {
      spent += s.totalCost;
      km += s.kilometersTraveled;
      totalLiters += (s.liters ?? 0.0);
      totalKwh += (s.kwh ?? 0.0);
      totalMj += (s.totalMj ?? 0.0);
    }

    final avgCostPerKm = km > 0 ? (spent / km) : 0.0;
    final avgKmPerL = (km > 0 && totalLiters > 0) ? (km / totalLiters) : null;
    final avgKmPerKwh = (km > 0 && totalKwh > 0) ? (km / totalKwh) : null;
    final avgKmPerMj = (km > 0 && totalMj > 0) ? (km / totalMj) : null;

    final efficiencyLabel =
        formatEfficiencyLabel(
          vehicleType: vehicle.vehicleType,
          kmPerLiter: avgKmPerL,
          kmPerKwh: avgKmPerKwh,
          kmPerMj: avgKmPerMj,
        ) ??
        "--";

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_car, color: AppTheme.accentPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  vehicle.displayName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              Text(
                "Gasto: R\$ ${spent.toPtBr(2)}",
                style: const TextStyle(color: Colors.grey),
              ),
              Text(
                "Rodado: ${km.toPtBr(0)} km",
                style: const TextStyle(color: Colors.grey),
              ),
              Text(
                "Custo: R\$ ${avgCostPerKm.toPtBr(2)}/km",
                style: const TextStyle(
                  color: AppTheme.accentPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "Eficiência: $efficiencyLabel",
                style: const TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            "Abastecimentos no mês (Custo/Km e Eficiência):",
            style: TextStyle(
              color: AppTheme.textLight,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _buildSuppliesBarChart(vehicle, supplies),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 8),
          _buildVehicleScheduleAlert(vehicle),
          _buildPublicMaintenanceComparison(vehicle, allMaintenances),
          const Text(
            "Manutenções e Tags:",
            style: TextStyle(
              color: AppTheme.textLight,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _buildMaintenancePatternsByTag(allMaintenances),
        ],
      ),
    );
  }

  String _formatTimeInterval(DateTime from, DateTime to) {
    final fromDate = DateTime.utc(from.year, from.month, from.day);
    final toDate = DateTime.utc(to.year, to.month, to.day);
    final days = toDate.difference(fromDate).inDays.abs();

    if (days == 0) return 'no mesmo dia';
    if (days < 30) return 'após $days ${days == 1 ? 'dia' : 'dias'}';

    final months = days ~/ 30;
    final remDays = days % 30;
    if (months < 12) {
      final mStr = '$months ${months == 1 ? 'mês' : 'meses'}';
      return 'após ${remDays > 0 ? '$mStr e $remDays d' : mStr}';
    }

    final years = months ~/ 12;
    final remMonths = months % 12;
    final yStr = '$years ${years == 1 ? 'ano' : 'anos'}';
    return 'após ${remMonths > 0 ? '$yStr e $remMonths m' : yStr}';
  }

  Widget _buildMaintenancePatternsByTag(List<MaintenanceModel> maintenances) {
    if (maintenances.isEmpty) {
      return const Text(
        "Nenhuma manutenção registrada para este veículo.",
        style: TextStyle(color: Colors.grey, fontSize: 13),
      );
    }

    // 1. Monta o histórico completo de cada tag no veículo (para manter as métricas/intervalos da tag)
    // Usamos totalCost = -1 quando o item não teve valor individual informado (incluso no pacote)
    final Map<String, List<MaintenanceModel>> historyByTag = {};
    for (final m in maintenances) {
      if (m.items.isEmpty) {
        historyByTag.putIfAbsent('Geral', () => []).add(m);
        continue;
      }
      for (final item in m.items) {
        final double itemCostOrSentinel =
            item.cost ?? (m.items.length == 1 ? m.totalCost : -1.0);
        historyByTag
            .putIfAbsent(item.itemName, () => [])
            .add(m.copyWith(totalCost: itemCostOrSentinel));
      }
    }

    // 2. Ordena as manutenções da mais recente para a mais antiga:
    // Lista de Manutenções -> Manutenção -> Lista de Tags (buildMaintenanceTagCard)
    final sortedMaintenances = [...maintenances]
      ..sort((a, b) {
        final cmp = b.maintenanceDate.compareTo(a.maintenanceDate);
        return cmp != 0
            ? cmp
            : b.maintenanceMileage.compareTo(a.maintenanceMileage);
      });

    return Column(
      children: sortedMaintenances.map((maintenance) {
        final tagNamesInThisMaintenance = maintenance.items.isEmpty
            ? <String>['Geral']
            : maintenance.items.map((i) => i.itemName).toList();

        final headerTitle = maintenance.revision
            ? "🔧 Revisão • ${tagNamesInThisMaintenance.length} ${tagNamesInThisMaintenance.length == 1 ? 'tag' : 'tags'}"
            : "Manutenção\n• ${tagNamesInThisMaintenance.length} ${tagNamesInThisMaintenance.length == 1 ? 'tag' : 'tags'}";

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF141C2B),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: maintenance.revision
                  ? Colors.amber.withValues(alpha: 0.5)
                  : Colors.white12,
            ),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              iconColor: Colors.amberAccent,
              collapsedIconColor: Colors.white54,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      headerTitle,
                      style: const TextStyle(
                        color: AppTheme.textLight,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Text(
                    "Total: R\$ ${maintenance.totalCost.toPtBr(2)}",
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  "${formatDatePtBr(maintenance.maintenanceDate)}  •  ${maintenance.maintenanceMileage.toPtBr(0)} km",
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
              children: tagNamesInThisMaintenance.map((tagName) {
                final list =
                    <MaintenanceModel>[...(historyByTag[tagName] ?? [])]
                      ..sort((a, b) {
                        final cmp = a.maintenanceMileage.compareTo(
                          b.maintenanceMileage,
                        );
                        return cmp != 0
                            ? cmp
                            : a.maintenanceDate.compareTo(b.maintenanceDate);
                      });

                final List<double> validPrices = list
                    .where((m) => m.price > 0)
                    .map<double>((m) => m.price)
                    .toList();
                final totalTagCost = validPrices.fold<double>(
                  0,
                  (acc, p) => acc + p,
                );

                final List<double> intervals = [
                  for (int i = 1; i < list.length; i++)
                    list[i].maintenanceMileage - list[i - 1].maintenanceMileage,
                ];
                final double? avgIntervalKm = intervals.isNotEmpty
                    ? intervals.fold<double>(0, (acc, v) => acc + v) /
                          intervals.length
                    : null;
                final String modeIntervalStr = calculateModeKm(intervals);
                final bool isDiscrepant =
                    avgIntervalKm != null &&
                    avgIntervalKm > 0 &&
                    isValueDiscrepant(intervals);

                final double avgPrice = validPrices.isNotEmpty
                    ? totalTagCost / validPrices.length
                    : 0;
                final String modePriceStr = calculateModePrice(validPrices);
                final bool isPriceDiscrepant =
                    avgPrice > 0 && isValueDiscrepant(validPrices);

                return AppTheme.buildMaintenanceTagCard(
                  tagName: tagName,
                  count: list.length,
                  rightLabel: validPrices.isNotEmpty
                      ? "Total: R\$ ${totalTagCost.toPtBr(2)}"
                      : "Incluso no total",
                  badges: [
                    if (validPrices.length > 1) ...[
                      AppTheme.buildMaintenanceStatBadge(
                        text: isPriceDiscrepant
                            ? "Custo Médio: ~R\$ ${avgPrice.toPtBr(2)} (Discrepante)"
                            : "Custo Médio: R\$ ${avgPrice.toPtBr(2)}",
                        color: Colors.greenAccent,
                        isDiscrepant: isPriceDiscrepant,
                        discrepantTooltip:
                            "Média pouco confiável: há custos muito altos e muito baixos registrados para esta tag.",
                      ),
                      AppTheme.buildMaintenanceStatBadge(
                        text: "Moda Custo: $modePriceStr",
                        color: Colors.greenAccent,
                      ),
                    ],
                    if (intervals.isNotEmpty) ...[
                      AppTheme.buildMaintenanceStatBadge(
                        text: isDiscrepant
                            ? "Média: ~${avgIntervalKm!.toPtBr(0)} km (Discrepante)"
                            : "Média: a cada ${avgIntervalKm!.toPtBr(0)} km",
                        color: Colors.amber,
                        isDiscrepant: isDiscrepant,
                        discrepantTooltip:
                            "Média pouco confiável: há intervalos muito altos e muito baixos entre as manutenções desta tag.",
                      ),
                      AppTheme.buildMaintenanceStatBadge(
                        text: "Moda: a cada $modeIntervalStr",
                        color: Colors.amberAccent,
                      ),
                    ],
                  ],
                  occurrences: List.generate(list.length, (index) {
                    final m = list[index];
                    Widget? intervalWidget;
                    if (index > 0) {
                      final prev = list[index - 1];
                      final diffKm =
                          m.maintenanceMileage - prev.maintenanceMileage;
                      final diffTime = _formatTimeInterval(
                        prev.maintenanceDate,
                        m.maintenanceDate,
                      );
                      intervalWidget = Padding(
                        padding: const EdgeInsets.only(
                          left: 10,
                          top: 6,
                          bottom: 6,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 2,
                              height: 22,
                              color: Colors.amber.withValues(alpha: 0.4),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: Colors.amber.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.sync_alt,
                                    size: 12,
                                    color: Colors.amber,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "+${diffKm.toPtBr(0)} km  •  $diffTime",
                                    style: const TextStyle(
                                      color: Colors.amber,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (intervalWidget != null) intervalWidget,
                        AppTheme.buildMaintenanceOccurrenceRow(
                          mileage: m.maintenanceMileage,
                          price: m.price > 0 ? m.price : null,
                          priceFallbackLabel: 'Incluso no total',
                          dateStr: formatDatePtBr(m.maintenanceDate),
                          topMargin: (index > 0 && intervalWidget == null)
                              ? 6
                              : 0,
                        ),
                      ],
                    );
                  }),
                );
              }).toList(),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSuppliesBarChart(
    VehicleModel vehicle,
    List<SupplyModel> supplies,
  ) {
    final showCost = _showCostByVehicle[vehicle.id] ?? true;
    final effUnit = efficiencyUnitFor(vehicle.vehicleType);
    final effDecimals = efficiencyDecimalsFor(vehicle.vehicleType);
    final sorted = supplies.where((s) => s.costPerKm > 0).toList()
      ..sort((a, b) => a.supplyDate.compareTo(b.supplyDate));
    if (sorted.isEmpty) {
      return const Text(
        "Sem abastecimentos neste mês.",
        style: TextStyle(color: Colors.grey, fontSize: 13),
      );
    }
    final points = <SupplyBarPoint>[];
    for (final s in sorted) {
      final date =
          "${s.supplyDate.day.toString().padLeft(2, '0')}/${s.supplyDate.month.toString().padLeft(2, '0')}";
      final eff = extractEfficiencyValue(
        vehicleType: vehicle.vehicleType,
        kmPerLiter: s.kmPerLiter,
        kmPerKwh: s.kmPerKwh,
        kmPerMj: s.kmPerMj,
      );
      final value = showCost ? s.costPerKm : eff;
      if (value == null || value <= 0) continue;

      points.add(
        SupplyBarPoint(
          value: value,
          label: date,
          tooltip: showCost
              ? "$date\nR\$ ${value.toPtBr(2)}/km"
              : "$date\n${value.toPtBr(effDecimals)} $effUnit",
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text("R\$/km"),
              selected: showCost,
              onSelected: (_) =>
                  setState(() => _showCostByVehicle[vehicle.id!] = true),
            ),
            ChoiceChip(
              label: Text(effUnit),
              selected: !showCost,
              onSelected: (_) =>
                  setState(() => _showCostByVehicle[vehicle.id!] = false),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (points.isEmpty)
          const Text(
            "Sem dados dessa métrica neste mês.",
            style: TextStyle(color: Colors.grey, fontSize: 13),
          )
        else
          SupplyBarChart(
            points: points,
            decimals: showCost ? 2 : effDecimals,
            lowerIsBetter: showCost,
          ),
      ],
    );
  }
}
