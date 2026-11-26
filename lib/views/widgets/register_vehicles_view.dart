import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/vehicle_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';
import 'package:smart_road_app/data/services/vehicles_catalog_api_service.dart';

class RegisterVehiclesView extends StatefulWidget {
  const RegisterVehiclesView({super.key});

  @override
  State<RegisterVehiclesView> createState() => _RegisterVehiclesViewState();
}

class _RegisterVehiclesViewState extends State<RegisterVehiclesView> {
  final _catalogService = sl<VehiclesCatalogApiService>();
  final _vehicleRepo = sl<VehicleRepository>();

  List<CatalogBrand> _brands = [];
  List<CatalogModel> _models = [];
  List<CatalogVersion> _versions = [];

  CatalogBrand? _selectedBrand;
  CatalogModel? _selectedModel;
  CatalogVersion? _selectedVersion;

  final _mileageController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadBrands();
  }

  @override
  void dispose() {
    _mileageController.dispose();
    super.dispose();
  }

  Future<void> _loadBrands() async {
    setState(() => _isLoading = true);
    try {
      final brands = await _catalogService.getBrands();
      if (mounted) {
        setState(() {
          _brands = brands;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar catálogo: $e')),
        );
      }
    }
  }

  Future<void> _onBrandChanged(CatalogBrand? brand) async {
    if (brand == null) return;
    setState(() {
      _selectedBrand = brand;
      _selectedModel = null;
      _selectedVersion = null;
      _models = [];
      _versions = [];
    });

    try {
      final models = await _catalogService.getModels(brand.id);
      if (mounted) {
        setState(() => _models = models);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao buscar modelos: $e')));
      }
    }
  }

  Future<void> _onModelChanged(CatalogModel? model) async {
    if (model == null) return;
    setState(() {
      _selectedModel = model;
      _selectedVersion = null;
      _versions = [];
    });

    try {
      final versions = await _catalogService.getVersions(model.id);
      if (mounted) {
        setState(() => _versions = versions);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao buscar versões: $e')));
      }
    }
  }

  Future<void> _saveVehicle() async {
    if (_selectedBrand == null ||
        _selectedModel == null ||
        _selectedVersion == null) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final mileage =
          double.tryParse(
            _mileageController.text
                .trim()
                .replaceAll('.', '')
                .replaceAll(',', '.'),
          ) ??
          0.0;
      final vehicle = VehicleModel(
        versionId: _selectedVersion!.id,
        brandName: _selectedBrand!.name,
        modelName: _selectedModel!.name,
        versionName: _selectedVersion!.name,
        modelYear: _selectedModel!.modelYear,
        vehicleType: _selectedVersion!.vehicleType,
        fuelCategory: _selectedVersion!.fuelCategory,
        tankCapacity: _selectedVersion!.tankCapacity,
        batteryCapacity: _selectedVersion!.batteryCapacity,
        mileage: mileage,
        synced: false,
      );

      await _vehicleRepo.insert(vehicle);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veículo cadastrado com sucesso!')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao salvar veículo: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Cadastrar Veículo'),
        backgroundColor: AppTheme.backgroundDark,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accentPrimary),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selecione no Catálogo',
                      style: TextStyle(
                        color: AppTheme.textLight,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 1. Marca
                    const Text(
                      'Marca',
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<CatalogBrand>(
                      initialValue: _selectedBrand,
                      hint: const Text('Selecione uma marca'),
                      dropdownColor: AppTheme.surfaceDark,
                      items: _brands.map((brand) {
                        return DropdownMenuItem(
                          value: brand,
                          child: Text(
                            brand.name,
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        );
                      }).toList(),
                      onChanged: _onBrandChanged,
                    ),
                    const SizedBox(height: 20),

                    // 2. Modelo
                    const Text(
                      'Modelo',
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<CatalogModel>(
                      initialValue: _selectedModel,
                      hint: const Text('Selecione um modelo'),
                      dropdownColor: AppTheme.surfaceDark,
                      items: _models.map((model) {
                        return DropdownMenuItem(
                          value: model,
                          child: Text(
                            '${model.name} (${model.modelYear})',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        );
                      }).toList(),
                      onChanged: _onModelChanged,
                    ),
                    const SizedBox(height: 20),

                    // 3. Versão
                    const Text(
                      'Versão',
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<CatalogVersion>(
                      isExpanded: true,
                      initialValue: _selectedVersion,
                      hint: const Text('Selecione uma versão'),
                      dropdownColor: AppTheme.surfaceDark,
                      items: _versions.map((version) {
                        return DropdownMenuItem(
                          value: version,
                          child: Text(
                            version.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setState(() => _selectedVersion = val),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Quilometragem Atual (KM)',
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      inputFormatters: [ThousandsFormatter()],
                      controller: _mileageController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        fillColor: Colors.white24,
                        hintText: 'Ex: 100 (em branco fica 0)',
                      ),
                      style: const TextStyle(color: AppTheme.textLight),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: (_selectedVersion == null || _isSaving)
                            ? null
                            : _saveVehicle,
                        child: _isSaving
                            ? const CircularProgressIndicator()
                            : const Text('SALVAR VEÍCULO'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
