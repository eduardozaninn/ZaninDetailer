enum VehicleType {
  car('car', 'Carro'),
  motorcycle('motorcycle', 'Moto');

  final String apiValue;
  final String label;

  const VehicleType(this.apiValue, this.label);

  static VehicleType fromApi(String? value) {
    return VehicleType.values.firstWhere(
      (type) => type.apiValue == value,
      orElse: () => VehicleType.car,
    );
  }
}
