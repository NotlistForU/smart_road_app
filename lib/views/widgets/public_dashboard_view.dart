import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/data/services/public_dashboard_service.dart';
import 'package:smart_road_app/data/services/vehicles_catalog_api_service.dart';
import 'package:smart_road_app/views/widgets/supply_bar_chart.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';

class PublicDashboardView extends StatefulWidget {
  const PublicDashboardView({super.key});

  @override
  State<PublicDashboardView> createState() => _PublicDashboardViewState();
}

class _PublicDashboardViewState extends State<PublicDashboardView> {
  final _catalogService = sl<VehiclesCatalogApiService>();
  final _publicSupplyService = sl<PublicDashboardService>();
  final _vehicleRepo = sl<VehicleRepository>();

  List<CatalogBrand> _brands = [];
  List<CatalogModel> _models = [];
  List<CatalogVersion> _versions = [];

  CatalogBrand? _selectedBrand;
  CatalogModel? _selectedModel;
  CatalogVersion? _selectedVersion;

  List<VehicleModel> _myVehicles = [];
  VehicleModel? _myVehicle; // atalho selecionado
  int _resetKey = 0; // força os dropdowns a limparem

  int? get _activeVersionId {
    return _selectedVersion?.id ?? _myVehicle?.versionId;
  }

  String? get _activeVehicleType {
    return _selectedVersion?.vehicleType ?? _myVehicle?.vehicleType;
  }

  String get _activeTitle {
    if (_selectedVersion != null) {
      return "${_selectedBrand!.name} ${_selectedModel!.name} ${_selectedVersion!.name}";
    }
    return _myVehicle?.fullName ?? '';
  }

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _filterFullYear =
      true; // Por padrão busca o ano inteiro para ter mais dados

  bool _isLoadingCatalog = true;
  bool _isLoadingMetrics = false;
  String? _errorMessage;

  List<PublicSupplyModel> _supplies = [];
  List<PublicMaintenanceModel> _maintenances = [];
  bool _showCostMetric = true;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadMyVehicles();
    _loadBrands();
  }

  Future<void> _loadMyVehicles() async {
    final all = await _vehicleRepo.findAll();
    // um chip por versão (dois carros da mesma versão têm o mesmo dado público)
    final byVersion = <int, VehicleModel>{};
    for (final v in all) {
      if (v.versionId != null) byVersion[v.versionId!] = v;
    }
    if (mounted) setState(() => _myVehicles = byVersion.values.toList());
  }

  Future<void> _onMyVehicleSelected(VehicleModel v) async {
    setState(() {
      _myVehicle = v;
      _selectedBrand = null;
      _selectedModel = null;
      _selectedVersion = null;
      _models = [];
      _versions = [];
      _supplies = [];
      _maintenances = [];
      _resetKey++;
    });
    await _fetchPublicMetrics();
  }

  Future<void> _loadBrands() async {
    setState(() {
      _isLoadingCatalog = true;
      _errorMessage = null;
    });
    try {
      final brands = await _catalogService.getBrands();
      if (mounted) {
        setState(() {
          _brands = brands;
          _isLoadingCatalog = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCatalog = false;
          _errorMessage =
              'Não foi possível conectar à API para carregar o catálogo público.';
        });
      }
    }
  }

  Future<void> _onBrandChanged(CatalogBrand? brand) async {
    setState(() {
      _selectedBrand = brand;
      _selectedModel = null;
      _selectedVersion = null;
      _myVehicle = null;
      _models = [];
      _versions = [];
      _supplies = [];
      _maintenances = [];
    });
    if (brand == null) return;

    try {
      final models = await _catalogService.getModels(brand.id);
      if (mounted) setState(() => _models = models);
    } catch (_) {}
  }

  Future<void> _onModelChanged(CatalogModel? model) async {
    setState(() {
      _selectedModel = model;
      _selectedVersion = null;
      _versions = [];
      _supplies = [];
      _maintenances = [];
    });
    if (model == null) return;

    try {
      final versions = await _catalogService.getVersions(model.id);
      if (mounted) setState(() => _versions = versions);
    } catch (_) {}
  }

  Future<void> _onVersionChanged(CatalogVersion? version) async {
    setState(() {
      _selectedVersion = version;
      _supplies = [];
      _maintenances = [];
    });
    if (version != null) {
      await _fetchPublicMetrics();
    }
  }

  Future<void> _fetchPublicMetrics() async {
    if (_activeVersionId == null) return;

    final currentReq = ++_requestId;

    setState(() {
      _isLoadingMetrics = true;
      _errorMessage = null;
    });

    try {
      final DateTime startDate = _filterFullYear
          ? DateTime(_selectedMonth.year, 1, 1, 0, 0, 0)
          : DateTime(_selectedMonth.year, _selectedMonth.month, 1, 0, 0, 0);

      final DateTime endDate = _filterFullYear
          ? DateTime(_selectedMonth.year, 12, 31, 23, 59, 59)
          : DateTime(
              _selectedMonth.year,
              _selectedMonth.month + 1,
              0,
              23,
              59,
              59,
            );

      final result = await _publicSupplyService.getPublicDashboardByVersion(
        versionId: _activeVersionId!,
        startDate: startDate,
        endDate: endDate,
      );

      if (!mounted || currentReq != _requestId) return;
      setState(() {
        _supplies = result.supplies;
        _maintenances = result.maintenances;
        _isLoadingMetrics = false;
      });
    } catch (e) {
      if (!mounted || currentReq != _requestId) return;
      setState(() {
        _isLoadingMetrics = false;
        _errorMessage = 'Erro ao buscar dados públicos desta versão.';
      });
    }
  }

  void _changePeriod(int offset) {
    setState(() {
      if (_filterFullYear) {
        _selectedMonth = DateTime(
          _selectedMonth.year + offset,
          _selectedMonth.month,
        );
      } else {
        _selectedMonth = DateTime(
          _selectedMonth.year,
          _selectedMonth.month + offset,
        );
      }
    });
    if (_activeVersionId != null) {
      _fetchPublicMetrics();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingCatalog) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.accentPrimary),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Dashboard Público",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Compare o consumo real registrado pela comunidade SmartRoad.",
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 16),
          if (_myVehicles.isNotEmpty) ...[
            const Text(
              "Meus veículos",
              style: TextStyle(
                color: AppTheme.textLight,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _myVehicles.map((v) {
                return ChoiceChip(
                  showCheckmark: false,
                  avatar: const Icon(Icons.directions_car, size: 18),
                  label: Text(v.fullName),
                  selected: _myVehicle?.versionId == v.versionId,
                  onSelected: (_) => _onMyVehicleSelected(v),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          // Seletor de Período (Ano todo vs Mês)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                AppTheme.buildPeriodNavigationRow(
                  label: _filterFullYear
                      ? "Ano ${_selectedMonth.year}"
                      : monthLabel(_selectedMonth),
                  onPrev: () => _changePeriod(-1),
                  onNext: () => _changePeriod(1),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text("Ano Inteiro"),
                      selected: _filterFullYear,
                      onSelected: (val) {
                        setState(() => _filterFullYear = true);
                        _fetchPublicMetrics();
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text("Por Mês"),
                      selected: !_filterFullYear,
                      onSelected: (val) {
                        setState(() => _filterFullYear = false);
                        _fetchPublicMetrics();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Filtros de Marca -> Modelo -> Versão
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                DropdownButtonFormField<CatalogBrand>(
                  key: ValueKey('brand$_resetKey'),
                  initialValue: _selectedBrand,
                  dropdownColor: AppTheme.surfaceDark,
                  decoration: const InputDecoration(
                    labelText: "Marca",
                    prefixIcon: Icon(Icons.factory_outlined),
                  ),
                  items: _brands
                      .map(
                        (b) => DropdownMenuItem(
                          value: b,
                          child: Text(
                            b.name,
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _onBrandChanged,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<CatalogModel>(
                  key: ValueKey('model$_resetKey'),
                  initialValue: _selectedModel,
                  dropdownColor: AppTheme.surfaceDark,
                  decoration: const InputDecoration(
                    labelText: "Modelo",
                    prefixIcon: Icon(Icons.directions_car_outlined),
                  ),
                  items: _models
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(
                            "${m.name} (${m.modelYear})",
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _selectedBrand == null ? null : _onModelChanged,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<CatalogVersion>(
                  key: ValueKey('version$_resetKey'),
                  initialValue: _selectedVersion,
                  dropdownColor: AppTheme.surfaceDark,
                  decoration: const InputDecoration(
                    labelText: "Versão",
                    prefixIcon: Icon(Icons.tune),
                  ),
                  items: _versions
                      .map(
                        (v) => DropdownMenuItem(
                          value: v,
                          child: Text(
                            v.name,
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _selectedModel == null ? null : _onVersionChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_errorMessage != null)
            Center(
              child: Column(
                children: [
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (_brands.isEmpty) _loadBrands();
                      if (_activeVersionId != null) _fetchPublicMetrics();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text("Tentar novamente"),
                  ),
                ],
              ),
            )
          else if (_isLoadingMetrics)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: CircularProgressIndicator(color: AppTheme.accentPrimary),
              ),
            )
          else if (_activeVersionId != null) ...[
            _buildPublicResultsCard(),
            const SizedBox(height: 16),
            _buildPublicMaintenancesCard(),
          ],
        ],
      ),
    );
  }

  double? _supplyEff(PublicSupplyModel s, String vehicleType) =>
      extractEfficiencyValue(
        vehicleType: vehicleType,
        kmPerLiter: s.kmPerLiter,
        kmPerKwh: s.kmPerKwh,
        kmPerMj: s.kmPerMj,
      );

  String _formatSupplyRealMetrics(PublicSupplyModel s, String vehicleType) {
    if (_showCostMetric) {
      return 'R\$ ${s.costPerKm.toPtBr(2)}/km';
    }

    final unit = efficiencyUnitFor(vehicleType);
    final eff = _supplyEff(s, vehicleType);
    final decimals = efficiencyDecimalsFor(vehicleType);
    var text = '${(eff ?? 0).toPtBr(decimals)} $unit';

    if (vehicleType == 'PLUGIN_HYBRID' && s.key != null) {
      final fuelPct = (s.key! * 100).round();
      text +=
          '\nKey ${s.key!.toPtBr(2)} ($fuelPct% Comb / ${100 - fuelPct}% Elét)';
    }
    return text;
  }

  Widget _buildPublicResultsCard() {
    if (_supplies.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          "Nenhum abastecimento público encontrado para esta versão neste período.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final vehicleType = _activeVehicleType!;
    final effUnit = efficiencyUnitFor(vehicleType);

    final validCosts = _supplies
        .map((s) => s.costPerKm)
        .where((c) => c > 0)
        .toList();
    final avgCostPerKm = validCosts.isNotEmpty
        ? validCosts.reduce((a, b) => a + b) / validCosts.length
        : 0.0;

    final validEffs = _supplies
        .map((s) => _supplyEff(s, vehicleType))
        .where((e) => e != null && e > 0)
        .cast<double>()
        .toList();
    final avgEff = validEffs.isNotEmpty
        ? validEffs.reduce((a, b) => a + b) / validEffs.length
        : null;

    final validKeys = _supplies
        .where((s) => s.key != null)
        .map((s) => s.key!)
        .toList();
    final avgKey = validKeys.isNotEmpty
        ? validKeys.reduce((a, b) => a + b) / validKeys.length
        : null;

    String avgSummary =
        "Média geral (${_supplies.length} abastecimentos): R\$ ${avgCostPerKm.toPtBr(2)}/km";
    if (avgEff != null) {
      avgSummary +=
          " • ${avgEff.toPtBr(efficiencyDecimalsFor(vehicleType))} $effUnit";
    }
    if (vehicleType == 'PLUGIN_HYBRID' && avgKey != null) {
      avgSummary += " • Key média: ${avgKey.toPtBr(2)}";
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accentPrimary.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_gas_station,
                color: AppTheme.accentPrimary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _activeTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            avgSummary,
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text("Ver por R\$/km")),
                  selected: _showCostMetric,
                  onSelected: (_) => setState(() => _showCostMetric = true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text("Ver por $effUnit")),
                  selected: !_showCostMetric,
                  onSelected: (_) => setState(() => _showCostMetric = false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            _showCostMetric
                ? "Todos os abastecimentos ordenados por Custo (R\$/km):"
                : "Todos os abastecimentos ordenados por Eficiência ($effUnit):",
            style: const TextStyle(
              color: AppTheme.textLight,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Clique e segure na barra para mostrar o valor.",
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 14),
          _buildPublicSuppliesBars(vehicleType),
        ],
      ),
    );
  }

  Widget _buildPublicSuppliesBars(String vehicleType) {
    final points = <SupplyBarPoint>[];

    for (final s in _supplies) {
      final val = _showCostMetric
          ? s.costPerKm
          : (_supplyEff(s, vehicleType) ?? 0.0);
      if (val > 0) {
        points.add(
          SupplyBarPoint(
            value: val,
            label: '',
            tooltip: _formatSupplyRealMetrics(s, vehicleType),
          ),
        );
      }
    }

    if (points.isEmpty) {
      return const Text(
        "Sem dados válidos para esta métrica neste período.",
        style: TextStyle(color: Colors.grey),
      );
    }

    return SupplyBarChart(
      points: points,
      decimals: _showCostMetric ? 2 : efficiencyDecimalsFor(vehicleType),
      lowerIsBetter: _showCostMetric,
    );
  }

  Widget _buildPublicMaintenancesCard() {
    if (_activeVersionId == null) return const SizedBox.shrink();

    final validMaintenances = _maintenances
        .where((m) => m.items.isNotEmpty)
        .toList();

    if (validMaintenances.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          "Nenhuma manutenção encontrada para esta versão nos últimos 5 anos.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    // 1. Monta o histórico de cada tag na versão (para os badges e ocorrências da tag)
    final Map<String, List<({double mileage, double? cost})>> historyByTag = {};
    for (final m in validMaintenances) {
      for (final item in m.items) {
        final rawTag = item.tagName.trim();
        if (rawTag.isEmpty) continue;
        final existingKey = historyByTag.keys.firstWhere(
          (k) => k.toLowerCase() == rawTag.toLowerCase(),
          orElse: () => rawTag,
        );
        final effectiveCost =
            item.cost ?? (m.items.length == 1 ? m.totalPrice : null);
        historyByTag.putIfAbsent(existingKey, () => []).add((
          mileage: m.maintenanceMileage,
          cost: effectiveCost,
        ));
      }
    }

    // 2. Ordena as manutenções por KM (maior para menor)
    final sortedMaintenances = [...validMaintenances]
      ..sort((a, b) => b.maintenanceMileage.compareTo(a.maintenanceMileage));

    // 3. Mediana geral por manutenção
    final allTotals =
        sortedMaintenances.map((m) => m.totalPrice).where((p) => p > 0).toList()
          ..sort();
    double medianOverallPrice = 0;
    if (allTotals.isNotEmpty) {
      final mid = allTotals.length ~/ 2;
      medianOverallPrice = allTotals.length.isOdd
          ? allTotals[mid]
          : (allTotals[mid - 1] + allTotals[mid]) / 2;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.build_outlined, color: Colors.amberAccent, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Padrões de Manutenção (Últimos 5 anos)",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "${sortedMaintenances.length} manutenção(ões) • Mediana por manutenção: R\$ ${medianOverallPrice.toPtBr(2)}",
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          ...sortedMaintenances.map((maintenance) {
            final headerTitle = maintenance.revision
                ? "🔧 Revisão • ${maintenance.items.length} ${maintenance.items.length == 1 ? 'tag' : 'tags'}"
                : "Manutenção \n • ${maintenance.items.length} ${maintenance.items.length == 1 ? 'tag' : 'tags'}";

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF141C2B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: maintenance.revision
                      ? Colors.amber.withValues(alpha: 0.5)
                      : Colors.white12,
                ),
              ),
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  iconColor: Colors.amberAccent,
                  collapsedIconColor: Colors.white54,
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          headerTitle,
                          style: const TextStyle(
                            color: AppTheme.textLight,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Text(
                        "Total: R\$ ${maintenance.totalPrice.toPtBr(2)}",
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      "Aos ${maintenance.maintenanceMileage.toPtBr(0)} km",
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                  children: maintenance.items.map((item) {
                    final rawTag = item.tagName.trim();
                    final tagKey = historyByTag.keys.firstWhere(
                      (k) => k.toLowerCase() == rawTag.toLowerCase(),
                      orElse: () => rawTag,
                    );
                    final list = <({double mileage, double? cost})>[
                      ...(historyByTag[tagKey] ?? []),
                    ]..sort((a, b) => a.mileage.compareTo(b.mileage));
                    final validPrices = list
                        .where((e) => e.cost != null && e.cost! > 0)
                        .map<double>((e) => e.cost!)
                        .toList();
                    final avgPrice = validPrices.isNotEmpty
                        ? validPrices.fold<double>(0, (acc, p) => acc + p) /
                              validPrices.length
                        : 0.0;
                    final avgKm =
                        list.fold<double>(0, (acc, e) => acc + e.mileage) /
                        list.length;
                    final modeKmStr = calculateModeKm(
                      list.map<double>((e) => e.mileage).toList(),
                    );

                    return AppTheme.buildMaintenanceTagCard(
                      tagName: tagKey,
                      count: list.length,
                      rightLabel: validPrices.isNotEmpty
                          ? "Média: R\$ ${avgPrice.toPtBr(2)}"
                          : "Incluso no total",
                      badges: [
                        AppTheme.buildMaintenanceStatBadge(
                          text: "KM Médio: ${avgKm.toPtBr(0)} km",
                          color: Colors.amber,
                        ),
                        AppTheme.buildMaintenanceStatBadge(
                          text: "Moda: $modeKmStr",
                          color: Colors.amberAccent,
                        ),
                      ],
                      occurrences: List.generate(list.length, (i) {
                        final occ = list[i];
                        return AppTheme.buildMaintenanceOccurrenceRow(
                          mileage: occ.mileage,
                          price: occ.cost,
                          priceFallbackLabel: 'Incluso no total',
                          topMargin: i > 0 ? 6 : 0,
                        );
                      }),
                    );
                  }).toList(),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
