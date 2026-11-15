import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/maintenance_repository.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';

class MaintenancesView extends StatefulWidget {
  final VehicleModel vehicle;
  const MaintenancesView({super.key, required this.vehicle});
  @override
  State<MaintenancesView> createState() => _MaintenancesViewState();
}

class _MaintenancesViewState extends State<MaintenancesView> {
  final _maintenanceRepo = sl<MaintenanceRepository>();
  final _vehicleRepo = sl<VehicleRepository>();
  late VehicleModel _vehicle;

  bool _isLoading = true;
  List<MaintenanceModel> _maintenances = [];
  List<MaintenanceScheduleModel> _schedules = [];

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
    _loadMaintenances();
    _maintenanceRepo.addListener(_onMaintenancesUpdated);
  }

  @override
  void dispose() {
    _maintenanceRepo.removeListener(_onMaintenancesUpdated);
    super.dispose();
  }

  void _onMaintenancesUpdated() async {
    if (_vehicle.id == null) return;
    final updatedList = await _maintenanceRepo.findAllByVehicleId(_vehicle.id!);
    final updatedSchedules = await _maintenanceRepo.findSchedulesByVehicleId(
      _vehicle.id!,
    );
    if (mounted) {
      setState(() {
        _maintenances = updatedList;
        _schedules = updatedSchedules;
      });
    }
  }

  Future<void> _loadMaintenances({bool sync = true}) async {
    final list = await _maintenanceRepo.findAllByVehicleId(_vehicle.id!);
    final schedules = await _maintenanceRepo.findSchedulesByVehicleId(
      _vehicle.id!,
    );
    if (mounted) {
      setState(() {
        _maintenances = list;
        _schedules = schedules;
        _isLoading = false;
      });
    }
    // Sincroniza em segundo plano sem travar a tela
    if (sync) {
      _maintenanceRepo.syncMaintenancesForVehicle(_vehicle).then((_) async {
        final updatedList = await _maintenanceRepo.findAllByVehicleId(
          _vehicle.id!,
        );
        final updatedSchedules = await _maintenanceRepo
            .findSchedulesByVehicleId(_vehicle.id!);
        if (mounted) {
          setState(() {
            _maintenances = updatedList;
            _schedules = updatedSchedules;
          });
        }
      });
    }
  }

  Future<void> _goToRegisterMaintenance() async {
    await context.push('/add-maintenanceRecord', extra: _vehicle);
    final fresh = await _vehicleRepo.findById(_vehicle.id!);
    if (fresh != null && mounted) {
      setState(() => _vehicle = fresh);
    }
    _loadMaintenances(sync: _maintenanceRepo.isUserLoggedIn);
  }

  Future<void> _deleteMaintenance(int id) async {
    final confirm = await AppTheme.confirmDeleteDialog(
      context,
      title: 'Excluir Manutenção',
      message: 'Deseja realmente excluir este registro de manutenção?',
    );
    if (confirm == true) {
      setState(() => _maintenances.removeWhere((m) => m.id == id));
      await _maintenanceRepo.delete(id);
      _loadMaintenances(sync: false);
    }
  }

  List<MaintenanceScheduleModel> get _pendingSchedules => _schedules
      .where((s) => s.status == MaintenanceScheduleStatus.pending)
      .toList();

  Future<void> _completeSchedule(MaintenanceScheduleModel schedule) async {
    await context.push(
      '/add-maintenanceRecord',
      extra: {'vehicle': _vehicle, 'schedule': schedule},
    );
    final fresh = await _vehicleRepo.findById(_vehicle.id!);
    if (fresh != null && mounted) {
      setState(() => _vehicle = fresh);
    }
    _loadMaintenances(sync: _maintenanceRepo.isUserLoggedIn);
  }

  Future<void> _deleteSchedule(int id) async {
    final confirm = await AppTheme.confirmDeleteDialog(
      context,
      title: 'Cancelar Agendamento',
      message: 'Deseja remover este agendamento de revisão futura?',
    );
    if (confirm == true) {
      await _maintenanceRepo.deleteSchedule(id);
      _loadMaintenances(sync: false);
    }
  }

  Future<void> _showScheduleRevisionSheet() async {
    final kmController = TextEditingController(
      text: (_vehicle.mileage + 10000).toPtBr(0),
    );
    final costController = TextEditingController();
    DateTime? selectedDate = DateTime.now().add(const Duration(days: 180));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 20,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Agendar Próxima Revisão',
                        style: TextStyle(
                          color: AppTheme.textLight,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'KM atual: ${_vehicle.mileage.toPtBr(0)} km • Os serviços poderão ser preenchidos quando você concluir a revisão.',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppTheme.buildFormField(
                        controller: kmController,
                        label: 'Quilometragem prevista (km)',
                        isNumber: true,
                        inputFormatters: [ThousandsFormatter()],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [5000, 10000, 15000].map((delta) {
                          return ActionChip(
                            backgroundColor: Colors.white10,
                            label: Text(
                              '+${(delta ~/ 1000)}.000 km',
                              style: const TextStyle(
                                color: AppTheme.textLight,
                                fontSize: 12,
                              ),
                            ),
                            onPressed: () {
                              kmController.text = (_vehicle.mileage + delta)
                                  .toPtBr(0);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(
                                Icons.event,
                                color: AppTheme.accentPrimary,
                              ),
                              label: Text(
                                selectedDate != null
                                    ? 'Data: ${formatDatePtBr(selectedDate!)}'
                                    : 'Selecionar data prevista',
                                style: const TextStyle(
                                  color: AppTheme.textLight,
                                ),
                              ),
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate:
                                      selectedDate ??
                                      DateTime.now().add(
                                        const Duration(days: 180),
                                      ),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 365 * 5),
                                  ),
                                );
                                if (picked != null) {
                                  setModalState(() => selectedDate = picked);
                                }
                              },
                            ),
                          ),
                          if (selectedDate != null)
                            IconButton(
                              icon: const Icon(
                                Icons.clear,
                                color: Colors.white54,
                              ),
                              onPressed: () =>
                                  setModalState(() => selectedDate = null),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            backgroundColor: Colors.white10,
                            label: const Text(
                              '+6 meses',
                              style: TextStyle(
                                color: AppTheme.textLight,
                                fontSize: 12,
                              ),
                            ),
                            onPressed: () => setModalState(() {
                              selectedDate = DateTime.now().add(
                                const Duration(days: 180),
                              );
                            }),
                          ),
                          ActionChip(
                            backgroundColor: Colors.white10,
                            label: const Text(
                              '+1 ano',
                              style: TextStyle(
                                color: AppTheme.textLight,
                                fontSize: 12,
                              ),
                            ),
                            onPressed: () => setModalState(() {
                              selectedDate = DateTime.now().add(
                                const Duration(days: 365),
                              );
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      AppTheme.buildFormField(
                        controller: costController,
                        label: 'Preço estimado (R\$) - opcional',
                        isNumber: true,
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(
                            Icons.alarm_add,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'SALVAR AGENDAMENTO',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () async {
                            final km = parsePtBr(kmController.text.trim());
                            final cost = parsePtBr(costController.text.trim());

                            if ((km == null || km <= 0) &&
                                selectedDate == null) {
                              AppTheme.showSnack(
                                context,
                                'Informe pelo menos o KM previsto ou a data prevista',
                              );
                              return;
                            }

                            final schedule = MaintenanceScheduleModel(
                              vehicleId: _vehicle.id!,
                              scheduledOdometer: km != null && km > 0
                                  ? km
                                  : null,
                              scheduledDate: selectedDate,
                              estimatedCost: cost != null && cost > 0
                                  ? cost
                                  : null,
                            );

                            Navigator.of(sheetContext).pop();
                            await _maintenanceRepo.insertSchedule(schedule);
                            if (!mounted) return;
                            AppTheme.showSnack(
                              this.context,
                              'Revisão futura agendada!',
                            );
                            _loadMaintenances(sync: false);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPendingSchedulesSection() {
    if (_pendingSchedules.isEmpty) return const SizedBox.shrink();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(
            'PRÓXIMAS REVISÕES AGENDADAS',
            style: TextStyle(
              color: Colors.amber,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ),
        ..._pendingSchedules.map((s) {
          final kmRemaining = s.scheduledOdometer != null
              ? s.scheduledOdometer! - _vehicle.mileage
              : null;
          final daysRemaining = s.scheduledDate != null
              ? s.scheduledDate!.difference(today).inDays
              : null;

          final isOverdue =
              (kmRemaining != null && kmRemaining <= 0) ||
              (daysRemaining != null && daysRemaining < 0);
          final isApproaching =
              !isOverdue &&
              ((kmRemaining != null && kmRemaining <= 1000) ||
                  (daysRemaining != null && daysRemaining <= 30));

          final statusColor = isOverdue
              ? Colors.redAccent
              : (isApproaching ? Colors.amber : AppTheme.accentPrimary);

          final statusLabel = isOverdue
              ? '⚠️ REVISÃO VENCIDA!'
              : (isApproaching ? '🔔 REVISÃO PRÓXIMA!' : '📅 REVISÃO AGENDADA');

          final parts = <String>[];
          if (s.scheduledOdometer != null) {
            final diffText = kmRemaining! <= 0
                ? 'atingiu ${s.scheduledOdometer!.toPtBr(0)} km'
                : 'faltam ${kmRemaining.toPtBr(0)} km (aos ${s.scheduledOdometer!.toPtBr(0)} km)';
            parts.add(diffText);
          }
          if (s.scheduledDate != null) {
            final dateText = daysRemaining! < 0
                ? 'venceu em ${formatDatePtBr(s.scheduledDate!)}'
                : daysRemaining == 0
                ? 'hoje (${formatDatePtBr(s.scheduledDate!)})'
                : 'em $daysRemaining dia(s) (${formatDatePtBr(s.scheduledDate!)})';
            parts.add(dateText);
          }

          return Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: statusColor.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    if (s.estimatedCost != null)
                      Text(
                        'Previsto: R\$ ${s.estimatedCost!.toPtBr(2)}',
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  parts.join(' • '),
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _deleteSchedule(s.id!),
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: Colors.white54,
                      ),
                      label: const Text(
                        'Cancelar',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: statusColor,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      onPressed: () => _completeSchedule(s),
                      icon: const Icon(
                        Icons.check_circle_outline,
                        size: 16,
                        color: Colors.black87,
                      ),
                      label: const Text(
                        'CONCLUIR REVISÃO',
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  double get _totalCost => _maintenances.fold(0.0, (acc, m) => acc + m.price);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: 'Agendar Próxima Revisão',
              icon: const Icon(Icons.event_available, color: Colors.amber),
              onPressed: _showScheduleRevisionSheet,
            ),
          ],
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.edit_outlined,
                color: AppTheme.accentPrimary,
              ), // Ícone de chave inglesa (manutenção)
              const SizedBox(width: 8), // Espaço entre o ícone e o texto
              Flexible(
                child: Text(
                  widget.vehicle.displayName,
                  overflow: TextOverflow
                      .ellipsis, // Evita erro se o nome for muito grande
                ),
              ),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.accentPrimary),
              )
            : (_maintenances.isEmpty && _pendingSchedules.isEmpty)
            ? AppTheme.buildEmptyState(
                icon: Icons.build_circle_outlined,
                message: 'Nenhuma manutenção registrada',
                buttonLabel: 'REGISTRAR MANUTENÇÃO',
                onPressed: _goToRegisterMaintenance,
              )
            : Column(
                children: [
                  Container(
                    margin: const EdgeInsets.all(16.0),
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total em Manutenções',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'R\$ ${_totalCost.toPtBr(2)}',
                              style: const TextStyle(
                                color: Colors.greenAccent,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${_maintenances.length} registro(s)',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  _buildPendingSchedulesSection(),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      itemCount: _maintenances.length,
                      itemBuilder: (context, index) {
                        final m = _maintenances[index];
                        return Card(
                          color: AppTheme.surfaceDark,
                          margin: const EdgeInsets.only(bottom: 12.0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          if (m.revision)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.amber.withValues(
                                                  alpha: 0.15,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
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
                                    AppTheme.buildSyncDeleteActions(
                                      synced: m.synced,
                                      onDelete: () => _deleteMaintenance(m.id!),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ...m.items.map(
                                  (item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6.0),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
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
                                if (m.description != null &&
                                    m.description!.trim().isNotEmpty) ...[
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
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${formatDatePtBr(m.maintenanceDate)} • ${m.maintenanceMileage.toPtBr(0)} km',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                        fontSize: 13,
                                      ),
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
                      },
                    ),
                  ),
                  AppTheme.buildBottomButton(
                    label: 'NOVA MANUTENÇÃO',
                    onPressed: _goToRegisterMaintenance,
                  ),
                ],
              ),
      ),
    );
  }
}
