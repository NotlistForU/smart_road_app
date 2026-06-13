import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/service_locator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../vehicles_catalog/data/vehicles_catalog_api_service.dart';
import '../../bloc/vehicle_bloc.dart';
import '../../bloc/vehicle_event.dart';
import '../../data/vehicle_model.dart';

class RegisterVehiclesView extends StatefulWidget {
  const RegisterVehiclesView({super.key});

  @override
  State<RegisterVehiclesView> createState() => _RegisterVehiclesViewState();
}

class _RegisterVehiclesViewState extends State<RegisterVehiclesView> {
  int currentStep = 0;
  final catalogService = sl<VehiclesCatalogApiService>();

  List<String> brands = [];
  bool loadingBrands = false;
  String? selectedBrand;

  List<String> models = [];
  bool loadingModels = false;
  String? selectedModel;

  List<String> versions = [];
  bool loadingVersions = false;
  String? selectedVersion;

  List<int> years = [];
  bool loadingYears = false;
  int? selectedYear;

  int? tankCapacity;
  bool loadingTankCapacity = false;

  final plateController = TextEditingController();
  final mileageController = TextEditingController();
  final purchasePriceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadBrands();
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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildStepIndicator(),
              const SizedBox(height: 24),

              Expanded(
                child: currentStep == 0
                    ? _buildCatalogStep()
                    : _buildVehicleDataStep(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              CircleAvatar(
                backgroundColor: currentStep >= 0
                    ? AppTheme.accentPrimary
                    : AppTheme.surfaceDark,
                child: const Text('1'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Catálogo',
                style: TextStyle(color: AppTheme.textLight),
              ),
            ],
          ),
        ),

        Container(
          height: 2,
          width: 40,
          color: currentStep >= 1
              ? AppTheme.accentPrimary
              : AppTheme.surfaceDark,
        ),

        Expanded(
          child: Column(
            children: [
              CircleAvatar(
                backgroundColor: currentStep >= 1
                    ? AppTheme.accentPrimary
                    : AppTheme.surfaceDark,
                child: const Text('2'),
              ),
              const SizedBox(height: 8),
              const Text('Dados', style: TextStyle(color: AppTheme.textLight)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCatalogStep() {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informações do veículo',
              style: TextStyle(
                color: AppTheme.textLight,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 24),

            Text('Marca', style: TextStyle(color: AppTheme.textLight)),
            const SizedBox(height: 16),
            Container(
              height: 56,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonFormField<String>(
                hint: const Text('Selecione uma marca'),
                value: selectedBrand,
                dropdownColor: AppTheme.surfaceDark,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: brands.map((brand) {
                  return DropdownMenuItem(
                    value: brand,
                    child: Text(
                      brand,
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                  );
                }).toList(),
                onChanged: (value) async {
                  if (value == null) return;

                  setState(() {
                    selectedBrand = value;
                  });

                  await loadModels(value);
                },
              ),
            ),
            const SizedBox(height: 24),

            Text('Modelo', style: TextStyle(color: AppTheme.textLight)),

            const SizedBox(height: 8),
            Container(
              height: 56,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonFormField<String>(
                value: selectedModel,
                dropdownColor: AppTheme.surfaceDark,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: models.map((model) {
                  return DropdownMenuItem(
                    value: model,
                    child: Text(
                      model,
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                  );
                }).toList(),
                onChanged: (value) async {
                  if (value == null) return;

                  setState(() {
                    selectedModel = value;
                  });

                  await loadVersions();
                },
              ),
            ),
            const SizedBox(height: 24),

            Text('Versão', style: TextStyle(color: AppTheme.textLight)),

            const SizedBox(height: 8),

            Container(
              height: 56,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonFormField<String>(
                value: selectedVersion,
                dropdownColor: AppTheme.surfaceDark,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: versions.map((version) {
                  return DropdownMenuItem(
                    value: version,
                    child: Text(
                      version,
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                  );
                }).toList(),
                onChanged: (value) async {
                  if (value == null) return;

                  setState(() {
                    selectedVersion = value;
                  });

                  await loadYears();
                },
              ),
            ),
            const SizedBox(height: 24),

            Text('Ano', style: TextStyle(color: AppTheme.textLight)),

            const SizedBox(height: 8),

            Container(
              height: 56,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonFormField<int>(
                value: selectedYear,
                dropdownColor: AppTheme.surfaceDark,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: years.map((year) {
                  return DropdownMenuItem<int>(
                    value: year,
                    child: Text(
                      year.toString(),
                      style: TextStyle(color: AppTheme.textLight),
                    ),
                  );
                }).toList(),
                onChanged: (value) async {
                  if (value == null) return;

                  setState(() {
                    selectedYear = value;
                  });

                  await loadTankCapacity();
                },
              ),
            ),
            const SizedBox(height: 24),

            if (tankCapacity != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accentPrimary),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_gas_station,
                      color: AppTheme.accentPrimary,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Text(
                        'Capacidade do tanque: $tankCapacity litros',
                        style: TextStyle(
                          color: AppTheme.textLight,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: tankCapacity == null
                    ? null
                    : () {
                        setState(() {
                          currentStep = 1;
                        });
                      },
                child: const Text('Próximo'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleDataStep() {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dados do veículo',
              style: TextStyle(
                color: AppTheme.textLight,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 24),

            Text('Placa', style: TextStyle(color: AppTheme.textLight)),

            const SizedBox(height: 8),

            TextField(
              decoration: InputDecoration(fillColor: Colors.white24),
              controller: plateController,
              style: const TextStyle(color: AppTheme.textLight),
            ),

            const SizedBox(height: 16),

            Text(
              'Quilometragem Atual',
              style: TextStyle(color: AppTheme.textLight),
            ),

            const SizedBox(height: 8),

            TextField(
              decoration: InputDecoration(fillColor: Colors.white24),
              controller: mileageController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: AppTheme.textLight),
            ),

            const SizedBox(height: 16),

            Text(
              'Preço de Compra',
              style: TextStyle(color: AppTheme.textLight),
            ),

            const SizedBox(height: 8),

            TextField(
              decoration: InputDecoration(fillColor: Colors.white24),
              controller: purchasePriceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(color: AppTheme.textLight),
            ),

            const SizedBox(height: 32),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        currentStep = 0;
                      });
                    },
                    child: const Text('Voltar'),
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: ElevatedButton(
                    onPressed: saveVehicle,
                    child: const Text('Salvar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> loadBrands() async {
    setState(() {
      loadingBrands = true;
      loadingModels = false;

      selectedModel = null;
      selectedVersion = null;
      selectedYear = null;

      models = [];
      versions = [];
      years = [];

      tankCapacity = null;
    });

    try {
      final result = await catalogService.getBrands();

      setState(() {
        brands = result;
        loadingBrands = false;
      });
    } catch (e) {
      setState(() {
        loadingBrands = false;
      });

      debugPrint(e.toString());
    }
  }

  Future<void> loadModels(String brand) async {
    setState(() {
      loadingModels = true;

      selectedModel = null;
      selectedVersion = null;
      selectedYear = null;

      models = [];
      versions = [];
      years = [];

      tankCapacity = null;
    });

    try {
      final result = await catalogService.getModels(brand);

      setState(() {
        models = result;
        loadingModels = false;
      });
    } catch (e) {
      setState(() {
        loadingModels = false;
      });

      debugPrint(e.toString());
    }
  }

  Future<void> loadVersions() async {
    if (selectedBrand == null || selectedModel == null) return;

    setState(() {
      loadingVersions = true;

      selectedVersion = null;
      selectedYear = null;
      years = [];
      tankCapacity = null;
    });

    try {
      final result = await catalogService.getVersions(
        selectedBrand!,
        selectedModel!,
      );

      setState(() {
        versions = result;
        loadingVersions = false;
      });
    } catch (e) {
      setState(() {
        loadingVersions = false;
      });

      debugPrint(e.toString());
    }
  }

  Future<void> loadYears() async {
    if (selectedBrand == null ||
        selectedModel == null ||
        selectedVersion == null) {
      return;
    }

    setState(() {
      loadingYears = true;

      selectedYear = null;
      years = [];
      tankCapacity = null;
    });

    try {
      final result = await catalogService.getYears(
        selectedBrand!,
        selectedModel!,
        selectedVersion!,
      );

      setState(() {
        years = result;
        loadingYears = false;
      });
    } catch (e) {
      setState(() {
        loadingYears = false;
      });

      debugPrint(e.toString());
    }
  }

  Future<void> loadTankCapacity() async {
    if (selectedBrand == null ||
        selectedModel == null ||
        selectedVersion == null ||
        selectedYear == null) {
      return;
    }

    setState(() {
      loadingTankCapacity = true;
      tankCapacity = null;
    });

    try {
      final result = await catalogService.getTankCapacity(
        selectedBrand!,
        selectedModel!,
        selectedVersion!,
        selectedYear!,
      );

      setState(() {
        tankCapacity = result;
        loadingTankCapacity = false;
      });
    } catch (e) {
      setState(() {
        loadingTankCapacity = false;
      });

      debugPrint(e.toString());
    }
  }

  Future<void> saveVehicle() async {
    if (selectedModel == null ||
        selectedVersion == null ||
        selectedYear == null ||
        tankCapacity == null) {
      return;
    }

    if (plateController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe a placa')));
      return;
    }

    if (mileageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe a quilometragem')));
      return;
    }

    if (purchasePriceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o valor de compra')),
      );
      return;
    }

    final vehicle = VehicleModel(
      // brandId: 1,
      brandName: selectedBrand,
      model: selectedModel!,
      version: selectedVersion!,
      licensePlate: plateController.text.trim(),
      manufactureYear: selectedYear!,
      purchasePrice:
          double.tryParse(purchasePriceController.text.replaceAll(',', '.')) ??
          0,
      currentMileage: int.tryParse(mileageController.text) ?? 0,
      fuelTankCapacity: tankCapacity!.toDouble(),
    );

    debugPrint((vehicle.toJson().toString()));
    context.read<VehicleBloc>().add(AddVehicle(vehicle));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Veículo enviado para cadastro')),
    );
  }
}
