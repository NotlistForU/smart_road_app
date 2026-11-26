import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';
import 'package:smart_road_app/data/models/supply_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/supply_repository.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/data/services/public_dashboard_service.dart';
import 'package:smart_road_app/views/widgets/supply_card.dart';
import 'package:fl_chart/fl_chart.dart';

class PersonalSuppliesDashboardPage extends StatefulWidget {
  final DateTime? initialMonth;
  final VehicleModel? initialVehicle;
  const PersonalSuppliesDashboardPage({
    super.key,
    this.initialMonth,
    this.initialVehicle,
  });
  @override
  State<PersonalSuppliesDashboardPage> createState() =>
      _PersonalSuppliesDashboardPageState();
}

class _PersonalSuppliesDashboardPageState
    extends State<PersonalSuppliesDashboardPage> {
  final _vehicleRepo = sl<VehicleRepository>();
  final _supplyRepo = sl<SupplyRepository>();
  final _publicService = sl<PublicDashboardService>();

  int _chartMetric = 0; // 0 = Consumo, 1 = Custo/km, 2 = Gasto
  bool _isLoading = true;
  bool _useMode = false; // false = Mediana, true = Moda
  late DateTime _selectedMonth;
  List<VehicleModel> _vehicles = [];
  VehicleModel? _selectedVehicle;
  List<SupplyModel> _supplies = [];
  List<PublicSupplyModel> _publicSupplies = [];

  @override
  void initState() {
    super.initState();
    final base = widget.initialMonth ?? DateTime.now();
    _selectedMonth = DateTime(base.year, base.month);
    _loadData();
  }

  Future<void> _loadData() async {
    final vehicles = await _vehicleRepo.findAll();
    final all = <SupplyModel>[];

    for (final v in vehicles) {
      if (v.id == null) continue;
      all.addAll(await _supplyRepo.findAllByVehicleId(v.id!));
    }

    VehicleModel? initialVehicle;
    if (vehicles.isNotEmpty) {
      initialVehicle = widget.initialVehicle != null
          ? vehicles.firstWhere(
              (v) => v.id == widget.initialVehicle!.id,
              orElse: () => vehicles.first,
            )
          : vehicles.firstWhere(
              (v) => v.versionId != null,
              orElse: () => vehicles.first,
            );
    }

    if (!mounted) return;
    setState(() {
      _vehicles = vehicles;
      _selectedVehicle = initialVehicle;
      _supplies = all;
      _isLoading = false;
    });

    await _loadPublicData();
  }

  Future<void> _loadPublicData() async {
    final versionId = _selectedVehicle?.versionId;
    if (versionId == null) {
      setState(() => _publicSupplies = []);
      return;
    }

    final start = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final end = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
      23,
      59,
      59,
    );

    try {
      final result = await _publicService.getPublicDashboardByVersion(
        versionId: versionId,
        startDate: start,
        endDate: end,
      );
      if (!mounted) return;
      setState(() => _publicSupplies = result.supplies);
    } catch (_) {
      if (!mounted) return;
      setState(() => _publicSupplies = []);
    }
  }

  Widget _buildMetricTile(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                color: AppTheme.textLight,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  double? _median(List<double> values) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) / 2;
  }

  double? _mode(List<double> values) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final ref = sorted[sorted.length ~/ 2];
    final binWidth = ref * 0.05; // faixa de 5%
    if (binWidth <= 0) return ref;
    final bins = <int, List<double>>{};
    for (final v in sorted) {
      bins.putIfAbsent((v / binWidth).floor(), () => []).add(v);
    }
    final best = bins.values.reduce((a, b) => b.length > a.length ? b : a);
    return best.reduce((a, b) => a + b) / best.length;
  }

  List<Widget> _buildFuelCountLines() {
    const labels = {
      'GASOLINE': 'Gasolina',
      'ETHANOL': 'Etanol',
      'DIESEL': 'Diesel',
    };
    final counts = <String, int>{};
    for (final p in _publicSupplies) {
      final f = p.fuelType;
      if (f == null) continue;
      counts[f] = (counts[f] ?? 0) + 1;
    }
    final parts = labels.entries
        .where((e) => (counts[e.key] ?? 0) > 0)
        .map((e) => '${e.value}: ${counts[e.key]}')
        .toList();
    if (parts.isEmpty) return [];
    return [
      const SizedBox(height: 8),
      Text(
        'Abastecimentos da comunidade:\n• ${parts.join('\n• ')}',
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
    ];
  }

  Widget _buildCommunityCard({
    required double? personalAvg,
    required String unit,
    required List<double> publicValues,
  }) {
    final decimals = unit == 'km/MJ' ? 2 : 1;
    final publicRef = _useMode ? _mode(publicValues) : _median(publicValues);
    final statLabel = _useMode ? 'Moda' : 'Mediana';
    double? diffPercent;
    if (personalAvg != null && publicRef != null && publicRef > 0) {
      final shownPersonal = double.parse(personalAvg.toStringAsFixed(decimals));
      final shownPublic = double.parse(publicRef.toStringAsFixed(decimals));
      if (shownPublic > 0) {
        diffPercent = ((shownPersonal - shownPublic) / shownPublic) * 100;
      }
    }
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
                const Expanded(
                  child: Text(
                    'Você vs Comunidade',
                    style: TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ChoiceChip(
                  label: const Text('Mediana'),
                  selected: !_useMode,
                  onSelected: (_) => setState(() => _useMode = false),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('Moda'),
                  selected: _useMode,
                  onSelected: (_) => setState(() => _useMode = true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (publicRef == null)
              const Text(
                'Sem dados suficientes da comunidade neste mês.',
                style: TextStyle(color: Colors.grey),
              )
            else ...[
              Text(
                'Sua média: ${personalAvg != null ? '${personalAvg.toPtBr(decimals)} $unit' : '-'}',
                style: const TextStyle(color: AppTheme.textLight, fontSize: 15),
              ),
              const SizedBox(height: 4),
              Text(
                '$statLabel da comunidade: ${publicRef.toPtBr(decimals)} $unit',
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
              if (diffPercent != null) ...[
                const SizedBox(height: 8),
                Text(
                  diffPercent.abs() < 0.05
                      ? 'Sua média é igual a $statLabel da comunidade'
                      : diffPercent >= 0
                      ? '+${diffPercent.toPtBr(1)}% mais econômico que a comunidade'
                      : '${diffPercent.toPtBr(1)}% abaixo da comunidade',
                  style: TextStyle(
                    color: diffPercent >= 0
                        ? Colors.greenAccent
                        : Colors.orangeAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
              ..._buildFuelCountLines(),
            ],
          ],
        ),
      ),
    );
  }

  _MonthSupplyMetrics _computeMonthMetrics(DateTime month) {
    final list = _supplies
        .where(
          (s) =>
              (_selectedVehicle == null ||
                  s.vehicleId == _selectedVehicle!.id) &&
              s.supplyDate.year == month.year &&
              s.supplyDate.month == month.month,
        )
        .toList();
    final totalCost = list.fold(0.0, (sum, s) => sum + s.totalCost);
    final totalKm = list.fold(0.0, (sum, s) => sum + s.kilometersTraveled);
    final totalLiters = list.fold(0.0, (sum, s) => sum + (s.liters ?? 0));
    final totalKwh = list.fold(0.0, (sum, s) => sum + (s.kwh ?? 0));
    final totalMj = list.fold(0.0, (sum, s) => sum + (s.totalMj ?? 0));
    final isHybridVehicle = _selectedVehicle?.vehicleType == 'PHEV';
    return _MonthSupplyMetrics(
      supplies: list,
      totalCost: totalCost,
      totalKm: totalKm,
      costPerKm: totalKm > 0 ? totalCost / totalKm : 0.0,
      avgKmPerLiter: totalLiters > 0 ? totalKm / totalLiters : null,
      avgKmPerKwh: totalKwh > 0 ? totalKm / totalKwh : null,
      avgKmPerMj: totalMj > 0 ? totalKm / totalMj : null,
      forceHybrid: isHybridVehicle,
    );
  }

  Widget _buildSelfComparisonRow({
    required String label,
    required String currentText,
    required String previousText,
    required double? currentValue,
    required double? previousValue,
    bool? higherIsBetter,
  }) {
    double? diffPercent;
    if (currentValue != null && previousValue != null && previousValue > 0) {
      diffPercent = ((currentValue - previousValue) / previousValue) * 100;
    }
    Color badgeColor = Colors.grey;
    String diffText = '—';
    if (diffPercent != null) {
      final isNeutral = diffPercent.abs() < 0.05;
      diffText = isNeutral
          ? '0,0%'
          : '${diffPercent > 0 ? '+' : ''}${diffPercent.toPtBr(1)}%';
      if (!isNeutral && higherIsBetter != null) {
        final improved = higherIsBetter ? diffPercent > 0 : diffPercent < 0;
        badgeColor = improved ? Colors.greenAccent : Colors.orangeAccent;
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Atual: $currentText • Ant.: $previousText',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            diffText,
            style: TextStyle(
              color: badgeColor,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelfComparisonCard({
    required _MonthSupplyMetrics current,
    required _MonthSupplyMetrics previous,
    required DateTime prevMonth,
  }) {
    final prevLabel =
        '${prevMonth.month.toString().padLeft(2, '0')}/${prevMonth.year}';
    return Card(
      margin: EdgeInsets.zero,
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.compare_arrows,
                  color: AppTheme.accentPrimary,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Você vs você',
                    style: TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (previous.isEmpty)
              Text(
                'Sem abastecimentos em $prevLabel para comparar.',
                style: const TextStyle(color: Colors.grey),
              )
            else ...[
              Text(
                'Comparativo com $prevLabel',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 8),
              _buildSelfComparisonRow(
                label: 'Gasto total',
                currentText: 'R\$ ${current.totalCost.toPtBr(2)}',
                previousText: 'R\$ ${previous.totalCost.toPtBr(2)}',
                currentValue: current.totalCost,
                previousValue: previous.totalCost,
                higherIsBetter: false,
              ),
              _buildSelfComparisonRow(
                label: 'KM rodados',
                currentText: '${current.totalKm.toPtBr(0)} km',
                previousText: '${previous.totalKm.toPtBr(0)} km',
                currentValue: current.totalKm,
                previousValue: previous.totalKm,
              ),
              _buildSelfComparisonRow(
                label: 'Custo por km',
                currentText: 'R\$ ${current.costPerKm.toPtBr(2)}',
                previousText: 'R\$ ${previous.costPerKm.toPtBr(2)}',
                currentValue: current.costPerKm,
                previousValue: previous.costPerKm,
                higherIsBetter: false,
              ),
              _buildSelfComparisonRow(
                label: 'Média de consumo',
                currentText: current.avgConsumption != null
                    ? '${current.avgConsumption!.toPtBr(1)} ${current.consumptionUnit}'
                    : '-',
                previousText: previous.avgConsumption != null
                    ? '${previous.avgConsumption!.toPtBr(1)} ${previous.consumptionUnit}'
                    : '-',
                currentValue: current.avgConsumption,
                previousValue: previous.avgConsumption,
                higherIsBetter: true,
              ),
            ],
            _buildEvolutionChart(),
          ],
        ),
      ),
    );
  }

  Widget _buildEvolutionChart() {
    final months = List.generate(
      6,
      (i) => DateTime(_selectedMonth.year, _selectedMonth.month - 5 + i),
    );
    final metrics = months.map(_computeMonthMetrics).toList();

    double? valueOf(_MonthSupplyMetrics m) {
      switch (_chartMetric) {
        case 0:
          return m.avgConsumption;
        case 1:
          return m.totalKm > 0 ? m.costPerKm : null;
        default:
          return m.isEmpty ? null : m.totalCost;
      }
    }

    final values = metrics.map(valueOf).toList();
    final validValues = values.whereType<double>().toList();

    final unit = _chartMetric == 0
        ? metrics
              .firstWhere(
                (m) => m.avgConsumption != null,
                orElse: () => metrics.last,
              )
              .consumptionUnit
        : _chartMetric == 1
        ? 'R\$/km'
        : 'R\$';

    final decimals = (_chartMetric == 0 && unit != 'km/MJ') ? 1 : 2;
    final maxVal = validValues.isEmpty
        ? 10.0
        : validValues.reduce((a, b) => a > b ? a : b);
    final maxY = maxVal <= 0 ? 10.0 : maxVal * 1.3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(color: Colors.white12, height: 24),
        const Text(
          'Evolução (6 meses)',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            ChoiceChip(
              label: const Text('Consumo'),
              selected: _chartMetric == 0,
              onSelected: (_) => setState(() => _chartMetric = 0),
            ),
            ChoiceChip(
              label: const Text('Custo/km'),
              selected: _chartMetric == 1,
              onSelected: (_) => setState(() => _chartMetric = 1),
            ),
            ChoiceChip(
              label: const Text('Gasto'),
              selected: _chartMetric == 2,
              onSelected: (_) => setState(() => _chartMetric = 2),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (validValues.length < 2)
          const Text(
            'Registre abastecimentos em pelo menos 2 meses para ver a evolução.',
            style: TextStyle(color: Colors.grey),
          )
        else
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: maxY,
                gridData: const FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  handleBuiltInTouches: true,
                  touchTooltipData: BarTouchTooltipData(
                    tooltipMargin: 8,
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      if (rod.toY <= 0) return null;
                      final m = months[group.x];
                      final label =
                          '${m.month.toString().padLeft(2, '0')}/${m.year}';
                      return BarTooltipItem(
                        '$label: ${rod.toY.toPtBr(decimals)} $unit',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(),
                  leftTitles: const AxisTitles(),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= values.length) {
                          return const SizedBox.shrink();
                        }
                        final v = values[i];
                        if (v == null || v <= 0) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          v.toPtBr(_chartMetric == 2 ? 0 : decimals),
                          style: const TextStyle(
                            color: AppTheme.textLight,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= months.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            months[i].month.toString().padLeft(2, '0'),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 11,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(months.length, (i) {
                  final v = values[i] ?? 0;
                  final isCurrent = i == months.length - 1;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: v,
                        width: 22,
                        color: isCurrent
                            ? AppTheme.accentPrimary
                            : AppTheme.accentPrimary.withValues(alpha: 0.55),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _computeMonthMetrics(_selectedMonth);
    final prevMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    final previous = _computeMonthMetrics(prevMonth);

    final monthSupplies = current.supplies;
    final totalCost = current.totalCost;
    final totalKm = current.totalKm;
    final costPerKm = current.costPerKm;
    final useHybrid = current.useHybrid;
    final useElectric = current.useElectric;
    final decimals = useHybrid ? 2 : 1;
    final publicValues = _publicSupplies
        .map(
          (p) => useHybrid
              ? p.kmPerMj
              : useElectric
              ? p.kmPerKwh
              : p.kmPerLiter,
        )
        .whereType<double>()
        .where((v) => v > 0)
        .toList();

    final monthLabel =
        '${_selectedMonth.month.toString().padLeft(2, '0')}/${_selectedMonth.year}';

    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: Text('Abastecimentos ($monthLabel)')),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.accentPrimary),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      _buildMetricTile(
                        'Total gasto',
                        'R\$ ${totalCost.toPtBr(2)}',
                      ),
                      const SizedBox(width: 10),
                      _buildMetricTile('KM rodados', '${totalKm.toPtBr(0)} km'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_vehicles.length > 1) ...[
                    DropdownButtonFormField<VehicleModel>(
                      initialValue: _selectedVehicle,
                      dropdownColor: AppTheme.surfaceDark,
                      decoration: const InputDecoration(labelText: 'Veículo'),
                      items: _vehicles
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(v.displayName),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        setState(() => _selectedVehicle = v);
                        _loadPublicData();
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      _buildMetricTile(
                        'Custo por km',
                        'R\$ ${costPerKm.toPtBr(2)}',
                      ),
                      const SizedBox(width: 10),
                      _buildMetricTile(
                        useHybrid
                            ? 'Eficiência energética'
                            : useElectric
                            ? 'Média elétrica'
                            : 'Média consumo',
                        current.avgConsumption != null
                            ? '${current.avgConsumption!.toPtBr(decimals)} ${current.consumptionUnit}'
                            : '-',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildSelfComparisonCard(
                    current: current,
                    previous: previous,
                    prevMonth: prevMonth,
                  ),
                  const SizedBox(height: 10),
                  _buildCommunityCard(
                    personalAvg: current.avgConsumption,
                    unit: current.consumptionUnit,
                    publicValues: publicValues,
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'Registros do mês (${monthSupplies.length})',
                      style: const TextStyle(
                        color: AppTheme.textLight,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (monthSupplies.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'Nenhum abastecimento neste mês.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ...monthSupplies.map((s) {
                      final vehicle = _vehicles
                          .cast<VehicleModel?>()
                          .firstWhere(
                            (v) => v?.id == s.vehicleId,
                            orElse: () => null,
                          );
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: SupplyCard(
                          supply: s,
                          vehicleType: vehicle?.vehicleType,
                          vehicleTitle: vehicle?.displayName,
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}

class _MonthSupplyMetrics {
  final List<SupplyModel> supplies;
  final double totalCost;
  final double totalKm;
  final double costPerKm;
  final double? avgKmPerLiter;
  final double? avgKmPerKwh;
  final double? avgKmPerMj;
  final bool forceHybrid;
  const _MonthSupplyMetrics({
    required this.supplies,
    required this.totalCost,
    required this.totalKm,
    required this.costPerKm,
    required this.avgKmPerLiter,
    required this.avgKmPerKwh,
    this.avgKmPerMj,
    this.forceHybrid = false,
  });
  bool get isEmpty => supplies.isEmpty;
  bool get useHybrid =>
      forceHybrid || (avgKmPerLiter != null && avgKmPerKwh != null);
  bool get useElectric =>
      !useHybrid && avgKmPerKwh != null && avgKmPerLiter == null;
  double? get avgConsumption => useHybrid
      ? avgKmPerMj
      : useElectric
      ? avgKmPerKwh
      : avgKmPerLiter;
  String get consumptionUnit => useHybrid
      ? 'km/MJ'
      : useElectric
      ? 'km/kWh'
      : 'km/L';
}
