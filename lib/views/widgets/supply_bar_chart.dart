import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';

/// Um abastecimento = uma barra.
class SupplyBarPoint {
  final double value; // valor da métrica selecionada (R$/km, km/L...)
  final String label; // texto embaixo da barra (ex: "05/11"), pode ser ''
  final String tooltip; // texto do balão ao tocar na barra

  const SupplyBarPoint({
    required this.value,
    required this.label,
    required this.tooltip,
  });
}

class SupplyBarChart extends StatelessWidget {
  final List<SupplyBarPoint> points;
  final int decimals;
  final bool lowerIsBetter; // true p/ R$/km, false p/ km/L

  const SupplyBarChart({
    super.key,
    required this.points,
    required this.decimals,
    required this.lowerIsBetter,
  });

  ({double value, int count}) _mode(List<double> values) {
    final sorted = [...values]..sort();
    final ref = sorted[sorted.length ~/ 2]; // só define a largura da faixa
    final binWidth = ref * 0.05;
    if (binWidth <= 0) return (value: ref, count: 1);
    final bins = <int, List<double>>{};
    for (final v in sorted) {
      bins.putIfAbsent((v / binWidth).floor(), () => []).add(v);
    }
    var best = bins.values.first;
    for (final b in bins.values) {
      if (b.length > best.length) best = b;
    }
    return (
      value: best.reduce((a, b) => a + b) / best.length,
      count: best.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();

    // Ordena pelo valor: valores parecidos ficam vizinhos, outliers vão pras pontas
    final sorted = [...points]..sort((a, b) => a.value.compareTo(b.value));
    final values = sorted.map((p) => p.value).toList();
    final mode = _mode(values);
    final modeValue = mode.value;
    final maxVal = values.reduce(math.max);

    bool isOutlier(double v) =>
        modeValue > 0 && (v - modeValue).abs() / modeValue > 0.30;

    final groups = <BarChartGroupData>[];
    for (int i = 0; i < sorted.length; i++) {
      final v = sorted[i].value;
      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: v,
              width: 18,
              color: isOutlier(v)
                  ? Colors.orangeAccent
                  : AppTheme.accentPrimary,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(5),
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Muitos abastecimentos? O gráfico fica mais largo e rola na horizontal
        final chartWidth = math.max(
          constraints.maxWidth,
          sorted.length * 34.0 + 48,
        );

        return _HorizontalScroll(
          showHint: chartWidth > constraints.maxWidth,
          child: SizedBox(
            width: chartWidth,
            height: 240,
            child: Padding(
              padding: const EdgeInsets.only(top: 16, right: 8),
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: maxVal * 1.2,
                  alignment: BarChartAlignment.spaceAround,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        const FlLine(color: Colors.white10, strokeWidth: 1),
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
                        reservedSize: 44,
                        getTitlesWidget: (value, meta) {
                          if (value == meta.max) return const SizedBox.shrink();
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              value.toPtBr(decimals),
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 10,
                              ),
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
                          if (i < 0 || i >= sorted.length) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              sorted[i].label,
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
                  // Linha tracejada da média geral
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      HorizontalLine(
                        y: modeValue,
                        color: Colors.white54,
                        strokeWidth: 1.5,
                        dashArray: [6, 4],
                        label: HorizontalLineLabel(
                          show: true,
                          alignment: Alignment.topLeft,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                          ),
                          labelResolver: (line) =>
                              'moda ${modeValue.toPtBr(decimals)} (${mode.count}x)',
                        ),
                      ),
                    ],
                  ),
                  // Balão ao tocar na barra
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppTheme.backgroundDark,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          sorted[group.x].tooltip,
                          const TextStyle(
                            color: AppTheme.textLight,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ),
                  barGroups: groups,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Rolagem horizontal com barra sempre visível + dica para o usuário.
class _HorizontalScroll extends StatefulWidget {
  final bool showHint;
  final Widget child;

  const _HorizontalScroll({required this.showHint, required this.child});

  @override
  State<_HorizontalScroll> createState() => _HorizontalScrollState();
}

class _HorizontalScrollState extends State<_HorizontalScroll> {
  // O Scrollbar horizontal precisa de um controller explícito
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Scrollbar(
          controller: _controller,
          thumbVisibility: true, // barra sempre visível
          trackVisibility: true, // mostra o "trilho" também
          child: SingleChildScrollView(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            // espaço embaixo para a barra não cobrir as datas
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: widget.child,
            ),
          ),
        ),
        if (widget.showHint)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.swipe, size: 16, color: Colors.grey),
                SizedBox(width: 6),
                Text(
                  'Deslize para o lado para ver todos',
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
