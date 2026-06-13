import 'package:equatable/equatable.dart';

import '../data/vehicle_model.dart';

abstract class VehicleEvent extends Equatable {
  const VehicleEvent();

  @override
  List<Object> get props => [];
}

class LoadVehicles extends VehicleEvent {}

class AddVehicle extends VehicleEvent {
  final VehicleModel vehicle;
  const AddVehicle(this.vehicle);

  @override
  List<Object> get props => [vehicle];
}
