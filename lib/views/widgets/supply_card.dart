import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/supply_model.dart';

class SupplyCard extends StatelessWidget {
  final SupplyModel supply;
  final String? vehicleType;
  final String? vehicleTitle;
  final VoidCallback? onDelete;

  const SupplyCard({
    super.key,
    required this.supply,
    this.vehicleType,
    this.vehicleTitle,
    this.onDelete,
  });

  String _formatSupplyTitle() {
    final parts = <String>[];
    if (supply.liters != null && supply.liters! > 0) {
      parts.add('${supply.liters!.toPtBr(1)} L • ${supply.fuelTypeString}');
    }
    if (supply.kwh != null && supply.kwh! > 0) {
      parts.add('${supply.kwh!.toPtBr(1)} kWh');
    }
    return parts.isEmpty ? 'Abastecimento' : parts.join(' + ');
  }

  void _showMjInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        title: const Text(
          'O que é km/MJ?',
          style: TextStyle(color: AppTheme.textLight),
        ),
        content: const Text(
          'MJ (megajoule) é uma unidade de energia. Como o híbrido plug-in '
          'usa combustível E eletricidade, não dá para comparar só em km/L '
          'ou km/kWh.\n\n'
          'Convertemos tudo para energia:\n'
          '• 1 litro de combustível ≈ 28,99 MJ\n'
          '• 1 kWh de eletricidade = 3,6 MJ\n\n'
          'km/MJ = quantos km você rodou para cada MJ de energia gasta '
          '(combustível + eletricidade). Quanto MAIOR, mais eficiente.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effLabel = formatEfficiencyLabel(
      vehicleType: vehicleType,
      kmPerLiter: supply.kmPerLiter,
      kmPerKwh: supply.kmPerKwh,
      kmPerMj: supply.kmPerMj,
    );

    return Card(
      color: AppTheme.surfaceDark,
      margin: const EdgeInsets.only(bottom: 12.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppTheme.backgroundDark,
          child: Icon(Icons.local_gas_station, color: AppTheme.accentPrimary),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (vehicleTitle != null) ...[
              Text(
                vehicleTitle!,
                style: const TextStyle(
                  color: AppTheme.accentPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
            ],
            Text(
              _formatSupplyTitle(),
              style: const TextStyle(
                color: AppTheme.textLight,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${formatDatePtBr(supply.supplyDate)} • R\$ ${supply.totalCost.toPtBr(2)} • Rodou: ${supply.kilometersTraveled.toPtBr(0)} km",
              style: const TextStyle(color: Colors.grey),
            ),
            if (effLabel != null)
              Row(
                children: [
                  Text(
                    effLabel,
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (vehicleType == 'PLUGIN_HYBRID')
                    InkWell(
                      onTap: () => _showMjInfo(context),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.help_outline,
                          size: 18,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
        trailing: onDelete != null
            ? AppTheme.buildSyncDeleteActions(
                synced: supply.synced,
                onDelete: onDelete!,
              )
            : null,
      ),
    );
  }
}
