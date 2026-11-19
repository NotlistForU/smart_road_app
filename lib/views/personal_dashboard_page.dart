import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';
import 'package:smart_road_app/data/models/supply_model.dart';
import 'package:smart_road_app/data/repositories/maintenance_repository.dart';
import 'package:smart_road_app/data/repositories/supply_repository.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';

class PersonalDashboardPage extends StatefulWidget {
  const PersonalDashboardPage({super.key});

  @override
  State<PersonalDashboardPage> createState() => _PersonalDashboardPageState();
}

class _PersonalDashboardPageState extends State<PersonalDashboardPage> {
  final _vehicleRepo = sl<VehicleRepository>();
  final _supplyRepo = sl<SupplyRepository>();
  final _maintenanceRepo = sl<MaintenanceRepository>();

  bool _isLoading = true;
  late DateTime _selectedMonth;
  List<SupplyModel> _supplies = [];
  List<MaintenanceModel> _maintenances = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _loadData();
  }

  Future<void> _loadData() async {
    final vehicles = await _vehicleRepo.findAll();
    final allSupplies = <SupplyModel>[];
    final allMaintenances = <MaintenanceModel>[];

    for (final v in vehicles) {
      if (v.id == null) continue;
      allSupplies.addAll(await _supplyRepo.findAllByVehicleId(v.id!));
      allMaintenances.addAll(await _maintenanceRepo.findAllByVehicleId(v.id!));
    }

    if (!mounted) return;
    setState(() {
      _supplies = allSupplies;
      _maintenances = allMaintenances;
      _isLoading = false;
    });
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
  }

  String _formatMonthTitle(DateTime date) {
    const months = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _buildBreakdownCard({
    required IconData icon,
    required Color color,
    required String label,
    required double amount,
    required double total,
    VoidCallback? onDetailsTap,
    required bool isNotEmpty,
  }) {
    final ratio = total > 0 ? (amount / total).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).toPtBr(0);

    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '$percent%',
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'R\$ ${amount.toPtBr(2)}',
              style: const TextStyle(
                color: AppTheme.textLight,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: AppTheme.backgroundDark,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            if (onDetailsTap != null) ...[
              const SizedBox(height: 8),
              Visibility(
                visible: isNotEmpty,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onDetailsTap,
                    icon: const Text('Detalhes'),
                    label: const Icon(Icons.chevron_right, size: 18),
                    style: TextButton.styleFrom(foregroundColor: color),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMonthSelector() {
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;

    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () => _changeMonth(-1),
              icon: const Icon(Icons.chevron_left, color: AppTheme.textLight),
            ),
            Text(
              _formatMonthTitle(_selectedMonth),
              style: const TextStyle(
                color: AppTheme.textLight,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              onPressed: isCurrentMonth ? null : () => _changeMonth(1),
              icon: Icon(
                Icons.chevron_right,
                color: isCurrentMonth ? Colors.white24 : AppTheme.textLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final suppliesInMonth = _supplies.where(
      (s) =>
          s.supplyDate.year == _selectedMonth.year &&
          s.supplyDate.month == _selectedMonth.month,
    );
    final suppliesTotal = suppliesInMonth.fold(
      0.0,
      (sum, s) => sum + s.totalCost,
    );

    final maintenancesInMonth = _maintenances
        .where(
          (m) =>
              m.maintenanceDate.year == _selectedMonth.year &&
              m.maintenanceDate.month == _selectedMonth.month,
        )
        .toList();
    final maintenancesTotal = maintenancesInMonth.fold(
      0.0,
      (sum, m) => sum + m.totalCost,
    );

    final total = suppliesTotal + maintenancesTotal;
    final monthLabel =
        '${_selectedMonth.month.toString().padLeft(2, '0')}/${_selectedMonth.year}';

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Pessoal')),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accentPrimary),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildMonthSelector(),
                const SizedBox(height: 12),
                Card(
                  color: AppTheme.surfaceDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total gasto no mês ($monthLabel)',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'R\$ ${total.toPtBr(2)}',
                          style: const TextStyle(
                            color: AppTheme.accentPrimary,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildBreakdownCard(
                  icon: Icons.local_gas_station,
                  color: Colors.blueAccent,
                  label: 'Abastecimentos',
                  amount: suppliesTotal,
                  total: total,
                  onDetailsTap: () => context.push(
                    '/personal-dashboard/supplies',
                    extra: _selectedMonth,
                  ),
                  isNotEmpty: suppliesInMonth.isNotEmpty,
                ),
                const SizedBox(height: 10),
                _buildBreakdownCard(
                  icon: Icons.build_outlined,
                  color: Colors.amberAccent,
                  label: 'Manutenções',
                  amount: maintenancesTotal,
                  total: total,
                  onDetailsTap: () => context.push(
                    '/personal-dashboard/maintenances',
                    extra: _selectedMonth,
                  ),
                  isNotEmpty: maintenancesInMonth.isNotEmpty,
                ),
              ],
            ),
    );
  }
}
