import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';
import 'package:smart_road_app/views/widgets/public_supplies_chart_sheet.dart';

class PublicSuppliesDashboardPage extends StatefulWidget {
  final List<PublicSupplyModel> supplies;
  final DateTime month;
  final String vehicleLabel;

  const PublicSuppliesDashboardPage({
    super.key,
    required this.supplies,
    required this.month,
    required this.vehicleLabel,
  });

  @override
  State<PublicSuppliesDashboardPage> createState() =>
      _PublicSuppliesDashboardPageState();
}

class _PublicSuppliesDashboardPageState
    extends State<PublicSuppliesDashboardPage> {
  bool _useMode = false; // false = Mediana, true = Moda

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
    return best.reduce((a, b) => a + b) / best.length;
  }

  double? _stat(List<double> values) =>
      _useMode ? _mode(values) : _median(values);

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

  @override
  Widget build(BuildContext context) {
    final kmLiters = widget.supplies
        .map((s) => s.kmPerLiter)
        .whereType<double>()
        .where((v) => v > 0)
        .toList();
    final kmKwh = widget.supplies
        .map((s) => s.kmPerKwh)
        .whereType<double>()
        .where((v) => v > 0)
        .toList();
    final kmMj = widget.supplies
        .map((s) => s.kmPerMj)
        .whereType<double>()
        .where((v) => v > 0)
        .toList();
    final costPerKmList = widget.supplies
        .map((s) => s.costPerKm)
        .where((v) => v > 0)
        .toList();

    final useElectric = kmKwh.isNotEmpty && kmLiters.isEmpty;
    final isHybrid = kmKwh.isEmpty && kmLiters.isEmpty && kmMj.isNotEmpty;
    final fuelKeys = widget.supplies
        .map((s) => s.key)
        .whereType<double>()
        .toList();
    final statConsumption = _stat(
      isHybrid ? kmMj : (useElectric ? kmKwh : kmLiters),
    );
    final statFuelPct = _stat(fuelKeys);
    final statCostPerKm = _stat(costPerKmList);
    final statKmMj = _stat(kmMj);
    final statLabel = _useMode ? 'Moda' : 'Mediana';
    final monthLabel =
        '${widget.month.month.toString().padLeft(2, '0')}/${widget.month.year}';

    return Scaffold(
      appBar: AppBar(title: Text('Abastecimentos ($monthLabel)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.vehicleLabel,
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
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
          Row(
            children: [
              _buildMetricTile(
                isHybrid ? '$statLabel km/MJ' : '$statLabel consumo',
                statConsumption != null
                    ? isHybrid
                          ? '${statConsumption.toPtBr(2)} km/MJ'
                          : '${statConsumption.toPtBr(1)} ${useElectric ? 'km/kWh' : 'km/L'}'
                    : '-',
              ),
              const SizedBox(width: 10),
              _buildMetricTile(
                '$statLabel custo/km',
                statCostPerKm != null ? 'R\$ ${statCostPerKm.toPtBr(2)}' : '-',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildMetricTile(
                isHybrid ? 'Energia ($statLabel)' : '$statLabel km/MJ',
                isHybrid
                    ? (statFuelPct != null
                          ? '${(statFuelPct * 100).toPtBr(0)}% L • ${((1 - statFuelPct) * 100).toPtBr(0)}% kWh'
                          : '-')
                    : (statKmMj != null ? '${statKmMj.toPtBr(2)} km/MJ' : '-'),
              ),
              const SizedBox(width: 10),
              _buildMetricTile('Registros', '${widget.supplies.length}'),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Registros da comunidade (${widget.supplies.length})',
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: widget.supplies.isEmpty
                    ? null
                    : () {
                        final primaryUnit = isHybrid
                            ? 'km/MJ'
                            : (useElectric ? 'km/kWh' : 'km/L');
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: AppTheme.surfaceDark,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                          ),
                          builder: (_) => PublicSuppliesChartSheet(
                            primaryLabel: primaryUnit,
                            primaryUnit: primaryUnit,
                            primaryDecimals: isHybrid ? 2 : 1,
                            isHybrid: isHybrid,
                            useElectric: useElectric,
                            supplies: widget.supplies,
                          ),
                        );
                      },
                icon: const Icon(Icons.bar_chart, size: 18),
                label: const Text('Ver gráfico'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...widget.supplies.map((s) {
            final consumption = s.kmPerLiter != null
                ? '${s.kmPerLiter!.toPtBr(1)} km/L'
                : s.kmPerKwh != null
                ? '${s.kmPerKwh!.toPtBr(1)} km/kWh'
                : s.kmPerMj != null
                ? '${s.kmPerMj!.toPtBr(2)} km/MJ'
                : '-';
            final subtitle = s.key != null
                ? '${(s.key! * 100).toPtBr(0)}% L • ${((1 - s.key!) * 100).toPtBr(0)}% kWh'
                : (s.kmPerLiter != null || s.kmPerKwh != null) &&
                      s.kmPerMj != null
                ? '${s.kmPerMj!.toPtBr(2)} km/MJ'
                : null;
            return Card(
              color: AppTheme.surfaceDark,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  consumption,
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: subtitle != null
                    ? Text(subtitle, style: const TextStyle(color: Colors.grey))
                    : null,
                trailing: Text(
                  'R\$ ${s.costPerKm.toPtBr(2)}/km',
                  style: const TextStyle(
                    color: Colors.blueAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
