import 'dart:math';

import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/maintenance_repository.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/data/services/public_dashboard_service.dart';
import 'package:smart_road_app/views/widgets/maintenance_card.dart';

class PersonalMaintenanceDashboardPage extends StatefulWidget {
  final DateTime? initialMonth;

  const PersonalMaintenanceDashboardPage({super.key, this.initialMonth});

  @override
  State<PersonalMaintenanceDashboardPage> createState() =>
      _PersonalMaintenanceDashboardPageState();
}

class _PersonalMaintenanceDashboardPageState
    extends State<PersonalMaintenanceDashboardPage> {
  final _vehicleRepo = sl<VehicleRepository>();
  final _maintenanceRepo = sl<MaintenanceRepository>();
  final _publicService = sl<PublicDashboardService>();

  bool _isLoading = true;
  bool _useMode = false; // false = Mediana, true = Moda
  late DateTime _selectedMonth;
  List<VehicleModel> _vehicles = [];
  VehicleModel? _selectedVehicle;
  List<MaintenanceModel> _maintenances = [];
  List<PublicMaintenanceModel> _publicMaintenances = [];

  @override
  void initState() {
    super.initState();
    final base = widget.initialMonth ?? DateTime.now();
    _selectedMonth = DateTime(base.year, base.month);
    _loadData();
  }

  Future<void> _loadData() async {
    final vehicles = await _vehicleRepo.findAll();
    final all = <MaintenanceModel>[];

    for (final v in vehicles) {
      if (v.id == null) continue;
      all.addAll(await _maintenanceRepo.findAllByVehicleId(v.id!));
    }

    VehicleModel? initialVehicle;
    if (vehicles.isNotEmpty) {
      initialVehicle = vehicles.firstWhere(
        (v) => v.versionId != null,
        orElse: () => vehicles.first,
      );
    }

    if (!mounted) return;
    setState(() {
      _vehicles = vehicles;
      _selectedVehicle = initialVehicle;
      _maintenances = all;
      _isLoading = false;
    });

    await _loadPublicData();
  }

  Future<void> _loadPublicData() async {
    final versionId = _selectedVehicle?.versionId;
    if (versionId == null) {
      setState(() => _publicMaintenances = []);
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
      setState(() => _publicMaintenances = result.maintenances);
    } catch (_) {
      if (!mounted) return;
      setState(() => _publicMaintenances = []);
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
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  double? _mode(List<double> values) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final ref = sorted[sorted.length ~/ 2];
    final binWidth = ref * 0.05;
    if (binWidth <= 0) return ref;
    final bins = <int, List<double>>{};
    for (final v in sorted) {
      bins.putIfAbsent((v / binWidth).floor(), () => []).add(v);
    }
    final best = bins.values.reduce((a, b) => b.length > a.length ? b : a);
    // Se a maior frequência encontrada for 1, nenhum valor/grupo se repetiu
    if (best.length <= 1) return null;

    return best.reduce((a, b) => a + b) / best.length;
  }

  Widget _buildCommunityCard({
    required double? personalAvg,
    required List<double> publicValues,
  }) {
    final bool amodal = _mode(publicValues) == null;
    final publicRef = _useMode ? _mode(publicValues) : _median(publicValues);
    final statLabel = _useMode ? 'Moda' : 'Mediana';
    double? diffPercent;
    if (personalAvg != null && publicRef != null && publicRef > 0) {
      diffPercent = ((personalAvg - publicRef) / publicRef) * 100;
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
                Visibility(
                  visible: !amodal,
                  child: ChoiceChip(
                    label: const Text('Moda'),
                    selected: _useMode,
                    onSelected: (_) => setState(() => _useMode = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (personalAvg == null || publicRef == null || diffPercent == null)
              const Text(
                'Sem dados suficientes da comunidade para comparar este veículo.',
                style: TextStyle(color: Colors.grey),
              )
            else ...[
              Text(
                'Seu ticket médio: R\$ ${personalAvg.toPtBr(2)} \n$statLabel pública: R\$ ${publicRef.toPtBr(2)}',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                diffPercent.abs() < 0.05
                    ? 'Seu gasto médio está igual ao da comunidade'
                    : diffPercent < 0
                    ? '${diffPercent.abs().toPtBr(1)}% mais econômico que a comunidade'
                    : '+${diffPercent.toPtBr(1)}% acima da comunidade',
                style: TextStyle(
                  color: diffPercent.abs() < 0.05
                      ? Colors.grey
                      : diffPercent < 0
                      ? Colors.greenAccent
                      : Colors.orangeAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  _ItemPrediction? _calculateNextPrediction() {
    final vehicle = _selectedVehicle;
    if (vehicle == null) return null;
    final vehicleMaintenances = _maintenances
        .where((m) => m.vehicleId == vehicle.id)
        .toList();
    // Agrupa as quilometragens registradas por itemId
    final kmsByItem = <int, List<double>>{};
    final nameByItem = <int, String>{};
    for (final m in vehicleMaintenances) {
      for (final item in m.items) {
        nameByItem[item.itemId] = item.itemName;
        kmsByItem.putIfAbsent(item.itemId, () => []).add(m.maintenanceMileage);
      }
    }
    final predictions = <_ItemPrediction>[];
    for (final entry in kmsByItem.entries) {
      final kms = entry.value..sort();
      if (kms.length < 2) continue;
      final intervals = <double>[];
      for (var i = 1; i < kms.length; i++) {
        final diff = kms[i] - kms[i - 1];
        if (diff > 0) intervals.add(diff);
      }
      if (intervals.isEmpty) continue;
      final avg = intervals.reduce((a, b) => a + b) / intervals.length;
      final variance = intervals.length > 1
          ? intervals
                    .map((x) => pow(x - avg, 2).toDouble())
                    .reduce((a, b) => a + b) /
                intervals.length
          : 0.0;
      final stdDev = sqrt(variance);
      final lastKm = kms.last;
      final predictedNextKm = lastKm + avg;
      final remainingKm = predictedNextKm - vehicle.mileage;
      predictions.add(
        _ItemPrediction(
          itemName: nameByItem[entry.key]!,
          occurrences: kms.length,
          intervalCount: intervals.length,
          avgInterval: avg,
          stdDev: stdDev,
          lastKm: lastKm,
          predictedNextKm: predictedNextKm,
          remainingKm: remainingKm,
        ),
      );
    }
    if (predictions.isEmpty) return null;
    // Prioriza o item com menor km restante (ou mais atrasado)
    predictions.sort((a, b) => a.remainingKm.compareTo(b.remainingKm));
    return predictions.first;
  }

  Widget _buildSelfPredictionCard() {
    final next = _calculateNextPrediction();
    final currentKm = _selectedVehicle?.mileage ?? 0;
    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.timeline, color: AppTheme.accentPrimary, size: 20),
                SizedBox(width: 8),
                Text(
                  'Você vs você',
                  style: TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (next == null)
              const Text(
                'Sem histórico suficiente de manutenções para prever quando será a próxima revisão.',
                style: TextStyle(color: Colors.grey),
              )
            else ...[
              Text(
                'Próxima manutenção prevista: ${next.itemName}',
                style: const TextStyle(
                  color: AppTheme.textLight,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                next.remainingKm <= 0
                    ? 'Atrasada em ${next.remainingKm.abs().toPtBr(0)} km (prevista para ${next.predictedNextKm.toPtBr(0)} km)'
                    : 'Faltam cerca de ${next.remainingKm.toPtBr(0)} km (prevista para ${next.predictedNextKm.toPtBr(0)} km)',
                style: TextStyle(
                  color: next.remainingKm <= 0
                      ? Colors.orangeAccent
                      : Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Por quê? Nos seus ${next.occurrences} registros de ${next.itemName}, '
                'você costuma trocar a cada ${next.avgInterval.toPtBr(0)} km'
                '${next.intervalCount > 1 ? ' (desvio padrão: ± ${next.stdDev.toPtBr(0)} km)' : ' (com base em 1 intervalo)'}. '
                'A última foi em ${next.lastKm.toPtBr(0)} km e o veículo está com ${currentKm.toPtBr(0)} km.',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
              if (next.stdDev > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Faixa esperada: ${(next.predictedNextKm - next.stdDev).toPtBr(0)} km a ${(next.predictedNextKm + next.stdDev).toPtBr(0)} km',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthMaintenances = _maintenances
        .where(
          (m) =>
              (_selectedVehicle == null ||
                  m.vehicleId == _selectedVehicle!.id) &&
              m.maintenanceDate.year == _selectedMonth.year &&
              m.maintenanceDate.month == _selectedMonth.month,
        )
        .toList();

    final totalCost = monthMaintenances.fold(
      0.0,
      (sum, m) => sum + m.totalCost,
    );
    final count = monthMaintenances.length;
    final avgTicket = count > 0 ? totalCost / count : null;
    final revisionsCount = monthMaintenances.where((m) => m.revision).length;

    final publicValues = _publicMaintenances
        .map((p) => p.totalPrice)
        .where((v) => v > 0)
        .toList();

    final monthLabel =
        '${_selectedMonth.month.toString().padLeft(2, '0')}/${_selectedMonth.year}';

    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: Text('Manutenções ($monthLabel)')),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.accentPrimary),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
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
                        'Total gasto',
                        'R\$ ${totalCost.toPtBr(2)}',
                      ),
                      const SizedBox(width: 10),
                      _buildMetricTile('Manutenções', '$count'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _buildMetricTile(
                        'Ticket médio',
                        avgTicket != null ? 'R\$ ${avgTicket.toPtBr(2)}' : '-',
                      ),
                      const SizedBox(width: 10),
                      _buildMetricTile('Revisões', '$revisionsCount'),
                    ],
                  ),

                  const SizedBox(height: 10),
                  _buildSelfPredictionCard(),
                  const SizedBox(height: 10),
                  _buildCommunityCard(
                    personalAvg: avgTicket,
                    publicValues: publicValues,
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'Registros do mês ($count)',
                      style: const TextStyle(
                        color: AppTheme.textLight,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (monthMaintenances.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'Nenhuma manutenção neste mês.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ...monthMaintenances.map((m) {
                      final vehicle = _vehicles
                          .cast<VehicleModel?>()
                          .firstWhere(
                            (v) => v?.id == m.vehicleId,
                            orElse: () => null,
                          );
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: MaintenanceCard(
                          maintenance: m,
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

class _ItemPrediction {
  final String itemName;
  final int occurrences;
  final int intervalCount;
  final double avgInterval;
  final double stdDev;
  final double lastKm;
  final double predictedNextKm;
  final double remainingKm;
  const _ItemPrediction({
    required this.itemName,
    required this.occurrences,
    required this.intervalCount,
    required this.avgInterval,
    required this.stdDev,
    required this.lastKm,
    required this.predictedNextKm,
    required this.remainingKm,
  });
}
