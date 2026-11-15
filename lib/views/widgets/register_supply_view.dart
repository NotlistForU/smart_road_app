import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/models/supply_model.dart';
import 'package:smart_road_app/data/models/vehicle_model.dart';
import 'package:smart_road_app/data/repositories/supply_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';

class RegisterSupplyView extends StatefulWidget {
  final VehicleModel vehicle;

  const RegisterSupplyView({super.key, required this.vehicle});

  @override
  State<RegisterSupplyView> createState() => _RegisterSupplyViewState();
}

class _RegisterSupplyViewState extends State<RegisterSupplyView> {
  final _supplyRepo = sl<SupplyRepository>();

  final _kmTraveledController = TextEditingController();
  final _litersController = TextEditingController();
  final _pricePerLiterController = TextEditingController();
  final _kwhController = TextEditingController();
  final _pricePerKwhController = TextEditingController();

  String _selectedFuelType = 'GASOLINE';

  VehicleModel get vehicle => widget.vehicle;

  bool _isSaving = false;

  bool get _usesFuel => vehicle.vehicleType != 'ELECTRIC';
  bool get _usesElectric => vehicle.vehicleType != 'COMBUSTION';

  @override
  void initState() {
    super.initState();
    // Se o carro for puramente Diesel, já inicia com DIESEL selecionado
    if (vehicle.fuelCategory == 'DIESEL') {
      _selectedFuelType = 'DIESEL';
    } else if (vehicle.fuelCategory == 'ETHANOL') {
      _selectedFuelType = 'ETHANOL';
    } else {
      _selectedFuelType = 'GASOLINE';
    }
  }

  Future<void> _saveSupply() async {
    final currentMileage = parsePtBr(_kmTraveledController.text);
    final liters = parsePtBr(_litersController.text);
    final pricePerLiter = parsePtBr(_pricePerLiterController.text);
    final kwh = parsePtBr(_kwhController.text);
    final pricePerKwh = parsePtBr(_pricePerKwhController.text);
    if (currentMileage == null || currentMileage <= vehicle.mileage) {
      AppTheme.showSnack(
        context,
        'O KM atual deve ser maior que o último KM (${vehicle.mileage.toPtBr(0)} km)',
      );
      return;
    }
    final kmTraveled = currentMileage - vehicle.mileage;
    if ((liters == null || liters <= 0) && (kwh == null || kwh <= 0)) {
      AppTheme.showSnack(context, 'Informe a quantidade de Litros ou kWh');
      return;
    }

    if (liters != null &&
        vehicle.tankCapacity != null &&
        liters > vehicle.tankCapacity!) {
      AppTheme.showSnack(
        context,
        'Litros ($liters L) excedem a capacidade do tanque (${vehicle.tankCapacity} L)!',
        isError: true,
      );
      return;
    }
    if (kwh != null &&
        vehicle.batteryCapacity != null &&
        kwh > vehicle.batteryCapacity!) {
      AppTheme.showSnack(
        context,
        'Recarga ($kwh kWh) excede a capacidade da bateria (${vehicle.batteryCapacity} kWh)!',
        isError: true,
      );
      return;
    }
    setState(() => _isSaving = true);

    try {
      final supply = SupplyModel(
        vehicleId: widget.vehicle.id!,
        supplyDate: DateTime.now(),
        kilometersTraveled: kmTraveled,
        fuelType: _usesFuel ? _selectedFuelType : null,
        liters: liters,
        pricePerLiter: pricePerLiter,
        kwh: kwh,
        pricePerKwh: pricePerKwh,
        synced: false,
      );

      await _supplyRepo.insert(supply);

      if (!mounted) return;
      AppTheme.showSnack(context, 'Abastecimento salvo com sucesso!');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppTheme.showSnack(context, 'Erro ao salvar: $e', isError: true);
    }
  }

  Widget _buildFuelButton(String label, String value, String tooltip) {
    final isSelected = _selectedFuelType == value;
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: () => setState(() => _selectedFuelType = value),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.accentPrimary : Colors.white10,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? AppTheme.accentPrimary : Colors.white24,
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textLight,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar Abastecimento')),
      body: AppTheme.buildFormCard([
        AppTheme.buildFormField(
          label:
              'Informe o KM atual no painel. \n(Último KM: ${vehicle.mileage.toPtBr(0)} km)',
          controller: _kmTraveledController,
          boldLabel: false,
          hint: 'Ex: ${(vehicle.mileage + 300).toPtBr(0)}',
          inputFormatters: [ThousandsFormatter()],
        ),
        const SizedBox(height: 16),
        if (_usesFuel) ...[
          const Text(
            'Tipo de Combustível',
            style: TextStyle(
              color: AppTheme.textLight,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (vehicle.fuelCategory == null ||
                  vehicle.fuelCategory == 'FLEX' ||
                  vehicle.fuelCategory == 'GASOLINE') ...[
                _buildFuelButton('G', 'GASOLINE', 'Gasolina (28,99 MJ/L)'),
                const SizedBox(width: 12),
              ],
              if (vehicle.fuelCategory == null ||
                  vehicle.fuelCategory == 'FLEX' ||
                  vehicle.fuelCategory == 'ETHANOL') ...[
                _buildFuelButton(
                  'E',
                  'ETHANOL',
                  'Etanol hidratado (20,09 MJ/L)',
                ),
                const SizedBox(width: 12),
              ],
              if (vehicle.fuelCategory == null ||
                  vehicle.fuelCategory == 'DIESEL') ...[
                _buildFuelButton('D', 'DIESEL', 'Diesel A (35,65 MJ/L)'),
              ],
            ],
          ),
          const SizedBox(height: 16),
          AppTheme.buildFormField(
            label: 'Litros Abastecidos (L)',
            controller: _litersController,
            boldLabel: false,
            hint: 'Ex: ${vehicle.tankCapacity?.toPtBr(1) ?? 50.0.toPtBr(1)} L',
            inputFormatters: [const DecimalInputFormatter(decimalPlaces: 1)],
          ),
          const SizedBox(height: 16),
          AppTheme.buildFormField(
            label: 'Preço por Litro (R\$)',
            controller: _pricePerLiterController,
            boldLabel: false,
            hint: 'Ex: 7,30',
            inputFormatters: [CurrencyInputFormatter()],
          ),
          const SizedBox(height: 16),
        ],
        if (_usesElectric) ...[
          AppTheme.buildFormField(
            label: 'Recarga Elétrica (kWh)',
            controller: _kwhController,
            boldLabel: false,
            hint:
                'Ex: ${vehicle.batteryCapacity?.toPtBr(1) ?? 1.3.toPtBr(1)} kWh',
            inputFormatters: [const DecimalInputFormatter(decimalPlaces: 1)],
          ),
          const SizedBox(height: 16),
          AppTheme.buildFormField(
            label: 'Preço por kWh (R\$)',
            controller: _pricePerKwhController,
            boldLabel: false,
            hint: 'Ex: 0,90',
            inputFormatters: [CurrencyInputFormatter()],
          ),
          const SizedBox(height: 16),
        ],
        const SizedBox(height: 8),
        AppTheme.buildSaveButton(
          label: 'SALVAR ABASTECIMENTO',
          isSaving: _isSaving,
          onPressed: _saveSupply,
        ),
      ]),
    );
  }
}
