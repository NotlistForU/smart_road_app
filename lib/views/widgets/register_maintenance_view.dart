import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/maintenance_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/maintenance_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/data/services/maintenance_catalog_api_service.dart';
import 'package:smart_road_app/views/widgets/maintenance_items_selector_sheet.dart';

class _DraftMaintenanceItem {
  final CatalogMaintenanceItem catalogItem;
  CatalogMaintenanceType selectedType;
  final TextEditingController costController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  bool showNotes = false;

  _DraftMaintenanceItem({
    required this.catalogItem,
    required this.selectedType,
  });

  void dispose() {
    costController.dispose();
    descriptionController.dispose();
  }
}

class RegisterMaintenanceView extends StatefulWidget {
  final VehicleModel vehicle;
  final MaintenanceScheduleModel? initialSchedule;
  const RegisterMaintenanceView({
    super.key,
    required this.vehicle,
    this.initialSchedule,
  });
  @override
  State<RegisterMaintenanceView> createState() =>
      _RegisterMaintenanceViewState();
}

class _RegisterMaintenanceViewState extends State<RegisterMaintenanceView> {
  final _maintenanceRepo = sl<MaintenanceRepository>();
  final _catalogService = sl<MaintenanceCatalogApiService>();

  final _mileageController = TextEditingController();
  final _generalDescriptionController = TextEditingController();
  final _totalPriceController = TextEditingController();

  final List<_DraftMaintenanceItem> _draftItems = [];

  bool _isRevision = false;
  bool _useClosedPackagePrice =
      false; // true = Valor fechado, false = Discriminado/Parcial
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final schedule = widget.initialSchedule;
    if (schedule != null) {
      _isRevision = true;
      _useClosedPackagePrice = true;
      final targetKm =
          (schedule.scheduledOdometer != null &&
              schedule.scheduledOdometer! >= widget.vehicle.mileage)
          ? schedule.scheduledOdometer!
          : widget.vehicle.mileage;
      _mileageController.text = targetKm > 0 ? targetKm.toPtBr(0) : '';
      if (schedule.estimatedCost != null && schedule.estimatedCost! > 0) {
        _totalPriceController.text = schedule.estimatedCost!.toPtBr(2);
      }
    } else {
      _mileageController.text = widget.vehicle.mileage > 0
          ? widget.vehicle.mileage.toPtBr(0)
          : '';
    }
  }

  @override
  void dispose() {
    _mileageController.dispose();
    _generalDescriptionController.dispose();
    _totalPriceController.dispose();
    for (final d in _draftItems) {
      d.dispose();
    }
    super.dispose();
  }

  void _setMode({required bool isRevision}) {
    setState(() {
      _isRevision = isRevision;
      // Em revisão periódica, o padrão mais comum é pacote fechado;
      // em manutenção avulsa, o padrão é valor por serviço.
      _useClosedPackagePrice = isRevision;
      _onItemCostsChanged();
    });
  }

  Future<void> _openItemsSelector() async {
    final alreadyIds = _draftItems.map((d) => d.catalogItem.id).toSet();
    final selected = await MaintenanceItemsSelectorSheet.show(
      context,
      catalogService: _catalogService,
      alreadyAddedItemIds: alreadyIds,
    );

    if (selected == null || selected.isEmpty) return;

    setState(() {
      for (final item in selected) {
        if (item.allowedTypes.isEmpty) continue;
        final defaultType = _catalogService.defaultTypeFor(item);
        final draft = _DraftMaintenanceItem(
          catalogItem: item,
          selectedType: defaultType,
        );
        draft.costController.addListener(_onItemCostsChanged);
        _draftItems.add(draft);
      }
      _onItemCostsChanged();
    });
  }

  void _removeDraftItem(int index) {
    setState(() {
      final removed = _draftItems.removeAt(index);
      removed.dispose();
      _onItemCostsChanged();
    });
  }

  void _onItemCostsChanged() {
    if (_useClosedPackagePrice || _draftItems.isEmpty) {
      setState(() {});
      return;
    }

    final parsedCosts = _draftItems
        .map((d) => parsePtBr(d.costController.text.trim()))
        .toList();

    final validCosts = parsedCosts
        .where((c) => c != null && c > 0)
        .cast<double>()
        .toList();

    // Quando TODOS os serviços têm custo preenchido (modo Discriminado),
    // atualiza o Valor Total automaticamente pela soma.
    if (validCosts.length == _draftItems.length) {
      final sum = validCosts.fold<double>(0, (acc, v) => acc + v);
      _totalPriceController.text = sum.toPtBr(2);
    }
    setState(() {});
  }

  double get _partialItemsSum {
    double sum = 0;
    for (final d in _draftItems) {
      final v = parsePtBr(d.costController.text.trim());
      if (v != null && v > 0) sum += v;
    }
    return sum;
  }

  bool get _allItemsHaveCost {
    if (_draftItems.isEmpty) return false;
    return _draftItems.every((d) {
      final v = parsePtBr(d.costController.text.trim());
      return v != null && v > 0;
    });
  }

  Future<void> _saveMaintenance() async {
    final mileage = parsePtBr(_mileageController.text);
    final description = _generalDescriptionController.text.trim();
    final totalCost = parsePtBr(_totalPriceController.text);

    if (mileage == null || mileage <= 0) {
      AppTheme.showSnack(
        context,
        'Informe uma quilometragem válida maior que zero',
      );
      return;
    }
    if (mileage < widget.vehicle.mileage) {
      AppTheme.showSnack(
        context,
        'O KM da manutenção não pode ser menor que o KM atual (${widget.vehicle.mileage.toPtBr(0)} km)',
      );
      return;
    }
    if (_draftItems.isEmpty) {
      AppTheme.showSnack(context, 'Selecione pelo menos um componente/serviço');
      return;
    }
    if (totalCost == null || totalCost <= 0) {
      AppTheme.showSnack(context, 'Informe o valor total válido em R\$');
      return;
    }

    final itemsToSave = <MaintenanceRecordItemModel>[];
    for (final d in _draftItems) {
      double? itemCost;
      if (!_useClosedPackagePrice) {
        final raw = d.costController.text.trim();
        if (raw.isNotEmpty) {
          final parsed = parsePtBr(raw);
          if (parsed != null && parsed > 0) {
            itemCost = parsed;
          }
        }
      }
      final notes = d.descriptionController.text.trim();

      itemsToSave.add(
        MaintenanceRecordItemModel(
          categoryId: d.catalogItem.categoryId,
          categoryName: d.catalogItem.categoryName,
          itemId: d.catalogItem.id,
          itemName: d.catalogItem.name,
          typeId: d.selectedType.id,
          typeCode: d.selectedType.code,
          typeName: d.selectedType.name,
          cost: itemCost,
          description: notes.isEmpty ? null : notes,
        ),
      );
    }

    setState(() => _isSaving = true);

    try {
      final maintenanceRecord = MaintenanceModel(
        vehicleId: widget.vehicle.id!,
        maintenanceDate: DateTime.now(),
        maintenanceMileage: mileage,
        description: description.isEmpty ? null : description,
        totalCost: totalCost,
        revision: _isRevision,
        items: itemsToSave,
        synced: false,
      );

      final localId = await _maintenanceRepo.insert(maintenanceRecord);
      if (widget.initialSchedule != null) {
        await _maintenanceRepo.completeScheduleWithMaintenance(
          schedule: widget.initialSchedule!,
          localMaintenanceId: localId,
        );
      }
      if (!mounted) return;
      AppTheme.showSnack(
        context,
        widget.initialSchedule != null
            ? 'Revisão concluída e registrada com sucesso!'
            : 'Manutenção registrada com sucesso!',
      );
      context.pop(localId);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppTheme.showSnack(context, 'Erro ao salvar: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text('Registrar Manutenção')),
        body: AppTheme.buildFormCard([
          // 1. SELETOR DE MODO (Manutenção Avulsa vs Revisão Periódica)
          Row(
            children: [
              Expanded(
                child: _buildModeButton(
                  label: 'Manutenção Avulsa',
                  icon: Icons.build_outlined,
                  selected: !_isRevision,
                  onTap: () => _setMode(isRevision: false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildModeButton(
                  label: 'Revisão Periódica',
                  icon: Icons.fact_check_outlined,
                  selected: _isRevision,
                  onTap: () => _setMode(isRevision: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. QUILOMETRAGEM
          AppTheme.buildFormField(
            label:
                'Quilometragem atual (Último KM: ${widget.vehicle.mileage.toPtBr(0)} km)',
            controller: _mileageController,
            hint: widget.vehicle.mileage.toPtBr(0),
            inputFormatters: [ThousandsFormatter()],
          ),

          const Divider(color: Colors.white24, height: 28),

          // 3. ETAPA 1: SERVIÇOS REALIZADOS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1. Serviços(${_draftItems.length})',
                style: const TextStyle(
                  color: AppTheme.accentPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Visibility(
                visible: _draftItems.isNotEmpty,
                child: OutlinedButton.icon(
                  onPressed: _openItemsSelector,
                  icon: const Icon(Icons.add, size: 20),
                  label: Text('Adicionar mais'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_draftItems.isEmpty)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.accentPrimary,
                  side: const BorderSide(color: AppTheme.accentPrimary),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _openItemsSelector,
                icon: const Icon(Icons.playlist_add_check),
                label: Text(
                  _isRevision
                      ? 'ABRIR CHECKLIST DE COMPONENTES'
                      : 'SELECIONAR COMPONENTE(S)',
                ),
              ),
            )
          else
            ...List.generate(_draftItems.length, _buildDraftServiceCard),

          const Divider(color: Colors.white24, height: 28),

          // 4. ETAPA 2: CUSTOS (SEPARADO DA SELEÇÃO)
          const Text(
            '2. Custos da Manutenção',
            style: TextStyle(
              color: AppTheme.accentPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Valor Total Fechado')),
                  selected: _useClosedPackagePrice,
                  selectedColor: AppTheme.accentPrimary,
                  backgroundColor: AppTheme.backgroundDark,
                  labelStyle: TextStyle(
                    color: _useClosedPackagePrice
                        ? Colors.white
                        : AppTheme.textLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    setState(() => _useClosedPackagePrice = true);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Por Serviço / Parcial')),
                  selected: !_useClosedPackagePrice,
                  selectedColor: AppTheme.accentPrimary,
                  backgroundColor: AppTheme.backgroundDark,
                  labelStyle: TextStyle(
                    color: !_useClosedPackagePrice
                        ? Colors.white
                        : AppTheme.textLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _useClosedPackagePrice = false;
                      _onItemCostsChanged();
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (!_useClosedPackagePrice && _draftItems.isNotEmpty) ...[
            const Text(
              'Informe os custos conhecidos por serviço (deixe em branco os que estiverem em pacote):',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ..._draftItems.map(_buildItemCostRow),
            if (!_allItemsHaveCost && _partialItemsSum > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Soma parcial informada: R\$ ${_partialItemsSum.toPtBr(2)} (informe o Valor Total geral abaixo)',
                  style: const TextStyle(color: Colors.amber, fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
          ],

          AppTheme.buildFormField(
            label: !_useClosedPackagePrice && _allItemsHaveCost
                ? 'Valor Total Calculado (R\$)'
                : 'Valor Total da Manutenção (R\$)',
            controller: _totalPriceController,
            hint: '0,00',
            inputFormatters: [CurrencyInputFormatter()],
          ),
          const SizedBox(height: 16),
          AppTheme.buildFormField(
            label: 'Observação Geral (opcional)',
            controller: _generalDescriptionController,
            isNumber: false,
            maxLines: 2,
            hint: 'Ex: Revisão na concessionária / Garantia de 6 meses',
          ),
          const SizedBox(height: 24),
          AppTheme.buildSaveButton(
            label: 'SALVAR MANUTENÇÃO',
            isSaving: _isSaving,
            onPressed: _saveMaintenance,
          ),
        ]),
      ),
    );
  }

  Widget _buildModeButton({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.accentPrimary.withValues(alpha: 0.2)
              : AppTheme.backgroundDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.accentPrimary : Colors.white12,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppTheme.accentPrimary : Colors.grey,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? AppTheme.textLight : Colors.grey,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDraftServiceCard(int index) {
    final draft = _draftItems[index];
    final allowedTypes = draft.catalogItem.allowedTypes;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.catalogItem.name,
                      style: const TextStyle(
                        color: AppTheme.textLight,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      draft.catalogItem.categoryName,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Adicionar observação no item',
                icon: Icon(
                  Icons.notes,
                  size: 18,
                  color: draft.showNotes ? AppTheme.accentPrimary : Colors.grey,
                ),
                onPressed: () =>
                    setState(() => draft.showNotes = !draft.showNotes),
              ),
              IconButton(
                tooltip: 'Remover componente',
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: Colors.redAccent,
                ),
                onPressed: () => _removeDraftItem(index),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (allowedTypes.length == 1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accentPrimary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Tipo único: ${draft.selectedType.name}',
                style: const TextStyle(
                  color: AppTheme.accentPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: allowedTypes.map((type) {
                final isSelected = draft.selectedType.id == type.id;
                return ChoiceChip(
                  label: Text(type.name),
                  selected: isSelected,
                  visualDensity: VisualDensity.compact,
                  selectedColor: AppTheme.accentPrimary,
                  backgroundColor: AppTheme.surfaceDark,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppTheme.textLight,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => draft.selectedType = type),
                );
              }).toList(),
            ),
          if (draft.showNotes) ...[
            const SizedBox(height: 8),
            TextField(
              controller: draft.descriptionController,
              style: const TextStyle(color: AppTheme.textLight, fontSize: 13),
              decoration: const InputDecoration(
                fillColor: Colors.white12,
                hintText: 'Detalhe deste serviço (ex: marca da peça)...',
                isDense: true,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemCostRow(_DraftMaintenanceItem draft) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              '${draft.selectedType.name} • ${draft.catalogItem.name}',
              style: const TextStyle(color: AppTheme.textLight, fontSize: 13),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: TextField(
              controller: draft.costController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [CurrencyInputFormatter()],
              style: const TextStyle(color: AppTheme.textLight, fontSize: 14),
              decoration: const InputDecoration(
                fillColor: Colors.white12,
                prefixText: 'R\$ ',
                hintText: '0,00',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
