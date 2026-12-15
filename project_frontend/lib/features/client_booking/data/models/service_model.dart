import '../../../../core/constants/vehicle_type.dart';

class ServiceModel {
  final int id;
  final String title;
  final String duration;
  final double price;
  final String imageUrl;
  final String? description;
  final VehicleType vehicleType;

  ServiceModel({
    required this.id,
    required this.title,
    required this.duration,
    required this.price,
    required this.imageUrl,
    this.description,
    this.vehicleType = VehicleType.car,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'] ?? 0,
      title: json['name'] ?? '',
      duration: json['duration_display'] ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      imageUrl: json['image_url'] ?? '',
      description: json['description'] as String?,
      vehicleType: VehicleType.fromApi(json['vehicle_type'] as String?),
    );
  }
}

class WorkModel {
  final String imageUrl;
  WorkModel({required this.imageUrl});
}
