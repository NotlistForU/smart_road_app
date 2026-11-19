import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';

class MaintenanceCard extends StatelessWidget {
  final MaintenanceModel maintenance;
  final String? vehicleTitle;
  final VoidCallback? onDelete;

  const MaintenanceCard({
    super.key,
    required this.maintenance,
    this.vehicleTitle,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final m = maintenance;

    return Card(
      color: AppTheme.surfaceDark,
      margin: const EdgeInsets.only(bottom: 12.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (vehicleTitle != null) ...[
              Row(
                children: [
                  const Icon(
                    Icons.directions_car,
                    size: 15,
                    color: AppTheme.accentPrimary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      vehicleTitle!,
                      style: const TextStyle(
                        color: AppTheme.accentPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Wrap(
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
                ),
                if (onDelete != null)
                  AppTheme.buildSyncDeleteActions(
                    synced: m.synced,
                    onDelete: onDelete!,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ...m.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '• ${item.typeName}: ${item.itemName}',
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
            if (m.description != null && m.description!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                m.description!,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const Divider(color: Colors.white10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${formatDatePtBr(m.maintenanceDate)} • ${m.maintenanceMileage.toPtBr(0)} km',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                Text(
                  'R\$ ${m.totalCost.toPtBr(2)}',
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
}
