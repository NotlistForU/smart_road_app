import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';

class PublicMaintenanceDashboardPage extends StatefulWidget {
  final List<PublicMaintenanceModel> maintenances;
  final DateTime month;
  final String vehicleLabel;

  const PublicMaintenanceDashboardPage({
    super.key,
    required this.maintenances,
    required this.month,
    required this.vehicleLabel,
  });

  @override
  State<PublicMaintenanceDashboardPage> createState() =>
      _PublicMaintenanceDashboardPageState();
}

class _PublicMaintenanceDashboardPageState
    extends State<PublicMaintenanceDashboardPage> {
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
    final prices = widget.maintenances
        .map((m) => m.totalPrice)
        .where((v) => v > 0)
        .toList();
    final mileages = widget.maintenances
        .map((m) => m.maintenanceMileage)
        .where((v) => v > 0)
        .toList();

    final statPrice = _stat(prices);
    final statMileage = _stat(mileages);
    final revisionsCount = widget.maintenances.where((m) => m.revision).length;
    final statLabel = _useMode ? 'Moda' : 'Mediana';
    final monthLabel =
        '${widget.month.month.toString().padLeft(2, '0')}/${widget.month.year}';

    return Scaffold(
      appBar: AppBar(title: Text('Manutenções ($monthLabel)')),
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
                '$statLabel valor',
                statPrice != null ? 'R\$ ${statPrice.toPtBr(2)}' : '-',
              ),
              const SizedBox(width: 10),
              _buildMetricTile('Revisões', '$revisionsCount'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildMetricTile(
                '$statLabel KM',
                statMileage != null ? '${statMileage.toPtBr(0)} km' : '-',
              ),
              const SizedBox(width: 10),
              _buildMetricTile('Registros', '${widget.maintenances.length}'),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Registros da comunidade (${widget.maintenances.length})',
            style: const TextStyle(
              color: AppTheme.textLight,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...widget.maintenances.map((m) {
            final title = m.revision
                ? 'Revisão • ${m.items.length} itens'
                : '${m.items.length} ${m.items.length == 1 ? 'item' : 'itens'}';
            final tags = m.items
                .map((i) => i.tagName)
                .where((t) => t.isNotEmpty)
                .take(3)
                .join(', ');
            final subtitle = tags.isNotEmpty
                ? '${m.maintenanceMileage.toPtBr(0)} km • $tags'
                : '${m.maintenanceMileage.toPtBr(0)} km';

            return Card(
              color: AppTheme.surfaceDark,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  subtitle,
                  style: const TextStyle(color: Colors.grey),
                ),
                trailing: Text(
                  'R\$ ${m.totalPrice.toPtBr(2)}',
                  style: const TextStyle(
                    color: Colors.amberAccent,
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
