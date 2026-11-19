import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';

class _MovingStatPoint {
  final DateTime date;
  final double mean;
  final double stdDev;
  final double upper;
  final double lower;

  const _MovingStatPoint({
    required this.date,
    required this.mean,
    required this.stdDev,
    required this.upper,
    required this.lower,
  });
}

class PublicSuppliesChartSheet extends StatefulWidget {
  final String primaryLabel;
  final String primaryUnit;
  final int primaryDecimals;
  final bool isHybrid;
  final bool useElectric;
  final List<PublicSupplyModel> supplies;

  const PublicSuppliesChartSheet({
    super.key,
    required this.primaryLabel,
    required this.primaryUnit,
    required this.primaryDecimals,
    required this.isHybrid,
    required this.useElectric,
    required this.supplies,
  });

  @override
  State<PublicSuppliesChartSheet> createState() =>
      _PublicSuppliesChartSheetState();
}

class _PublicSuppliesChartSheetState extends State<PublicSuppliesChartSheet> {
  bool _showCost = false;

  double? _extractValue(PublicSupplyModel s) {
    if (_showCost) return s.costPerKm > 0 ? s.costPerKm : null;
    final v = widget.isHybrid
        ? s.kmPerMj
        : (widget.useElectric ? s.kmPerKwh : s.kmPerLiter);
    return (v != null && v > 0) ? v : null;
  }

  List<_MovingStatPoint> _buildMovingStats({int window = 5}) {
    final timed = <({DateTime date, double value})>[];
    for (final s in widget.supplies) {
      final v = _extractValue(s);
      if (s.supplyDate != null && v != null) {
        timed.add((date: s.supplyDate!, value: v));
      }
    }
    if (timed.isEmpty) return [];

    timed.sort((a, b) => a.date.compareTo(b.date));

    final result = <_MovingStatPoint>[];
    for (int i = 0; i < timed.length; i++) {
      final start = math.max(0, i - window + 1);
      final slice = timed.sublist(start, i + 1);
      final mean =
          slice.fold<double>(0.0, (sum, p) => sum + p.value) / slice.length;
      final variance =
          slice.fold<double>(
            0.0,
            (sum, p) => sum + math.pow(p.value - mean, 2),
          ) /
          slice.length;
      final stdDev = math.sqrt(variance);

      result.add(
        _MovingStatPoint(
          date: timed[i].date,
          mean: mean,
          stdDev: stdDev,
          upper: mean + stdDev,
          lower: math.max(0.0, mean - stdDev),
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final unit = _showCost ? 'R\$/km' : widget.primaryUnit;
    final decimals = _showCost ? 2 : widget.primaryDecimals;
    final points = _buildMovingStats(window: 5);

    double minY = 0;
    double maxY = 10;
    if (points.isNotEmpty) {
      final low = points.map((p) => p.lower).reduce(math.min);
      final high = points.map((p) => p.upper).reduce(math.max);
      final pad = math.max((high - low) * 0.15, 0.5);
      minY = math.max(0.0, low - pad);
      maxY = high + pad;
    }

    final xStep = points.length <= 6 ? 1 : (points.length / 5).ceil();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          24 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tendência da comunidade',
                    style: TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ChoiceChip(
                  label: Text(widget.primaryLabel),
                  selected: !_showCost,
                  onSelected: (_) => setState(() => _showCost = false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Custo/km (R\$)'),
                  selected: _showCost,
                  onSelected: (_) => setState(() => _showCost = true),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (points.length < 2)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'Sem dados suficientes com data para montar a tendência.',
                    style: TextStyle(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 230,
                child: BarChart(
                  BarChartData(
                    minY: minY,
                    maxY: maxY,
                    gridData: const FlGridData(
                      show: true,
                      drawVerticalLine: false,
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final p = points[group.x];
                          final d =
                              '${p.date.day.toString().padLeft(2, '0')}/${p.date.month.toString().padLeft(2, '0')}';
                          return BarTooltipItem(
                            '$d\nMédia: ${p.mean.toPtBr(decimals)} $unit\n± DP: ${p.stdDev.toPtBr(decimals)} $unit',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 42,
                          getTitlesWidget: (value, meta) => Text(
                            value.toPtBr(decimals),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx < 0 ||
                                idx >= points.length ||
                                idx % xStep != 0) {
                              return const SizedBox.shrink();
                            }
                            final d = points[idx].date;
                            final label =
                                '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                label,
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 10,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(points.length, (i) {
                      final p = points[i];
                      final mainWidth = points.length > 15 ? 6.0 : 12.0;
                      return BarChartGroupData(
                        x: i,
                        barsSpace: 2,
                        barRods: [
                          BarChartRodData(
                            toY: p.mean,
                            width: mainWidth,
                            color: Colors.amber,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                          BarChartRodData(
                            fromY: p.lower,
                            toY: p.upper,
                            width: 4,
                            color: Colors.blueAccent.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Barra amarela: média móvel (últimos 5 registros)\nBarra azul : intervalo ±1 desvio padrão',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
