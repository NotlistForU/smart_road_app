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

  Widget _buildTopItemsCard() {
    final counts = <String, int>{};
    final costsByTag = <String, List<double>>{};
    for (final m in widget.maintenances) {
      for (final item in m.items) {
        final name = item.tagName.trim();
        if (name.isEmpty) continue;
        counts[name] = (counts[name] ?? 0) + 1;
        if (item.cost != null && item.cost! > 0) {
          costsByTag.putIfAbsent(name, () => []).add(item.cost!);
        }
      }
    }
    if (counts.isEmpty) return const SizedBox.shrink();
    final topEntries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top5 = topEntries.take(5).toList();
    final maxCount = top5.first.value;
    final statLabel = _useMode ? 'Moda' : 'Mediana';
    return Card(
      margin: EdgeInsets.zero,
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Itens mais frequentes ($statLabel de custo)',
              style: const TextStyle(
                color: AppTheme.textLight,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...top5.map((e) {
              final ratio = maxCount > 0 ? e.value / maxCount : 0.0;
              final itemStatCost = _stat(costsByTag[e.key] ?? []);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${e.key} (${e.value}x)',
                            style: const TextStyle(
                              color: AppTheme.textLight,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          itemStatCost != null
                              ? 'R\$ ${itemStatCost.toPtBr(2)}'
                              : '-',
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: Colors.white10,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.accentPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildPublicMaintenanceCard(PublicMaintenanceModel m) {
    return Card(
      color: AppTheme.surfaceDark,
      margin: const EdgeInsets.only(bottom: 12, left: 0, right: 0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (m.revision)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '🔧 REVISÃO',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                Text(
                  '${m.items.length} serviço(s)',
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...m.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '• ${item.tagName}',
                        style: const TextStyle(
                          color: AppTheme.textLight,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (item.cost != null)
                      Text(
                        'R\$ ${item.cost!.toPtBr(2)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(color: Colors.white10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Aos ${m.maintenanceMileage.toPtBr(0)} km',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                Text(
                  'R\$ ${m.totalPrice.toPtBr(2)}',
                  style: const TextStyle(
                    color: AppTheme.accentPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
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

    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: Text('Manutenções (Últimos 5 anos)')),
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
            const SizedBox(height: 12),
            _buildTopItemsCard(),
            const SizedBox(height: 18),
            Row(
              children: [
                Text(
                  'Registros da comunidade (${widget.maintenances.length})',
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...widget.maintenances.map(_buildPublicMaintenanceCard),
          ],
        ),
      ),
    );
  }
}
