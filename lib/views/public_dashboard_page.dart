import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/pubblic_dashboard_model.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/data/services/public_dashboard_service.dart';
import 'package:smart_road_app/data/services/vehicles_catalog_api_service.dart';

class PublicDashboardPage extends StatefulWidget {
  const PublicDashboardPage({super.key});

  @override
  State<PublicDashboardPage> createState() => _PublicDashboardPageState();
}

class _PublicDashboardPageState extends State<PublicDashboardPage> {
  final _catalogService = sl<VehiclesCatalogApiService>();
  final _publicService = sl<PublicDashboardService>();
  bool _isLoading = false;
  late DateTime _selectedMonth;
  List<CatalogBrand> _brands = [];
  List<CatalogModel> _models = [];
  List<CatalogVersion> _versions = [];
  CatalogBrand? _selectedBrand;
  CatalogModel? _selectedModel;
  CatalogVersion? _selectedVersion;
  List<PublicSupplyModel> _supplies = [];
  List<PublicMaintenanceModel> _maintenances = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _loadBrands();
  }

  Future<void> _loadBrands() async {
    try {
      final brands = await _catalogService.getBrands();
      if (!mounted) return;
      setState(() => _brands = brands);
    } catch (_) {}
  }

  Future<void> _onBrandChanged(CatalogBrand? brand) async {
    setState(() {
      _selectedBrand = brand;
      _selectedModel = null;
      _selectedVersion = null;
      _models = [];
      _versions = [];
      _supplies = [];
      _maintenances = [];
    });
    if (brand == null) return;
    final models = await _catalogService.getModels(brand.id);
    if (!mounted) return;
    setState(() => _models = models);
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
    final versions = await _catalogService.getVersions(model.id);
    if (!mounted) return;
    setState(() => _versions = versions);
  }

  Future<void> _loadPublicData() async {
    final versionId = _selectedVersion?.id;
    if (versionId == null) return;
    setState(() => _isLoading = true);
    final start = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final end = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
      23,
      59,
      59,
    );
    try {
      final result = await _publicService.getPublicDashboardByVersion(
        versionId: versionId,
        startDate: start,
        endDate: end,
      );
      if (!mounted) return;
      setState(() {
        _supplies = result.supplies;
        _maintenances = result.maintenances;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _supplies = [];
        _maintenances = [];
        _isLoading = false;
      });
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
    _loadPublicData();
  }

  double? _median(List<double> values) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  Widget _buildMonthSelector() {
    final label =
        '${_selectedMonth.month.toString().padLeft(2, '0')}/${_selectedMonth.year}';
    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: AppTheme.textLight),
            onPressed: () => _changeMonth(-1),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textLight,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, color: AppTheme.textLight),
            onPressed: () => _changeMonth(1),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String mainValue,
    required String footer,
    VoidCallback? onDetailsTap,
  }) {
    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (onDetailsTap != null)
                  TextButton(
                    onPressed: onDetailsTap,
                    child: const Text('Detalhes'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Text(
              mainValue,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              footer,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kmLiters = _supplies
        .map((s) => s.kmPerLiter)
        .whereType<double>()
        .where((v) => v > 0)
        .toList();
    final kmKwh = _supplies
        .map((s) => s.kmPerKwh)
        .whereType<double>()
        .where((v) => v > 0)
        .toList();
    final costPerKmList = _supplies
        .map((s) => s.costPerKm)
        .where((v) => v > 0)
        .toList();

    final kmMj = _supplies
        .map((s) => s.kmPerMj)
        .whereType<double>()
        .where((v) => v > 0)
        .toList();
    final useElectric = kmKwh.isNotEmpty && kmLiters.isEmpty;
    final isHybrid = kmKwh.isEmpty && kmLiters.isEmpty && kmMj.isNotEmpty;
    final medianConsumption = _median(
      isHybrid ? kmMj : (useElectric ? kmKwh : kmLiters),
    );
    final medianCostPerKm = _median(costPerKmList);

    final maintPrices = _maintenances
        .map((m) => m.totalPrice)
        .where((v) => v > 0)
        .toList();
    final medianMaintPrice = _median(maintPrices);
    final revisionsCount = _maintenances.where((m) => m.revision).length;

    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text('Dashboard da Comunidade')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildMonthSelector(),
            const SizedBox(height: 10),
            DropdownButtonFormField<CatalogBrand>(
              initialValue: _selectedBrand,
              dropdownColor: AppTheme.surfaceDark,
              decoration: const InputDecoration(labelText: 'Marca'),
              items: _brands
                  .map((b) => DropdownMenuItem(value: b, child: Text(b.name)))
                  .toList(),
              onChanged: _onBrandChanged,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<CatalogModel>(
              initialValue: _selectedModel,
              dropdownColor: AppTheme.surfaceDark,
              decoration: const InputDecoration(labelText: 'Modelo'),
              items: _models
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text('${m.name} (${m.modelYear})'),
                    ),
                  )
                  .toList(),
              onChanged: _onModelChanged,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<CatalogVersion>(
              initialValue: _selectedVersion,
              dropdownColor: AppTheme.surfaceDark,
              decoration: const InputDecoration(labelText: 'Versão'),
              items: _versions
                  .map((v) => DropdownMenuItem(value: v, child: Text(v.name)))
                  .toList(),
              onChanged: (v) {
                setState(() => _selectedVersion = v);
                _loadPublicData();
              },
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(
                    color: AppTheme.accentPrimary,
                  ),
                ),
              )
            else if (_selectedVersion == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Selecione marca, modelo e versão para ver os dados.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else ...[
              _buildSummaryCard(
                icon: Icons.local_gas_station,
                color: Colors.blueAccent,
                title: 'Abastecimentos da Comunidade',
                subtitle: '${_supplies.length} registros no mês',
                mainValue: medianConsumption != null
                    ? isHybrid
                          ? '${medianConsumption.toPtBr(2)} km/MJ'
                          : '${medianConsumption.toPtBr(1)} ${useElectric ? 'km/kWh' : 'km/L'}'
                    : 'Sem dados',
                footer: medianCostPerKm != null
                    ? 'Mediana custo/km: R\$ ${medianCostPerKm.toPtBr(2)}'
                    : 'Sem custo/km registrado',
                onDetailsTap: _supplies.isEmpty
                    ? null
                    : () => context.push(
                        '/public-dashboard/supplies',
                        extra: {
                          'supplies': _supplies,
                          'month': _selectedMonth,
                          'vehicleLabel':
                              '${_selectedBrand?.name ?? ''} ${_selectedModel?.name ?? ''} ${_selectedVersion?.name ?? ''}'
                                  .trim(),
                        },
                      ),
              ),
              const SizedBox(height: 10),
              _buildSummaryCard(
                icon: Icons.build_outlined,
                color: Colors.amberAccent,
                title: 'Manutenções da Comunidade',
                subtitle: '${_maintenances.length} registros no mês',
                mainValue: medianMaintPrice != null
                    ? 'R\$ ${medianMaintPrice.toPtBr(2)}'
                    : 'Sem dados',
                footer: 'Mediana por manutenção • $revisionsCount revisões',
                onDetailsTap: _maintenances.isEmpty
                    ? null
                    : () => context.push(
                        '/public-dashboard/maintenances',
                        extra: {
                          'maintenances': _maintenances,
                          'month': _selectedMonth,
                          'vehicleLabel':
                              '${_selectedBrand?.name ?? ''} ${_selectedModel?.name ?? ''} ${_selectedVersion?.name ?? ''}'
                                  .trim(),
                        },
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
