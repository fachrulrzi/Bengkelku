class BookingModel {
  final String id;
  final String customerId;
  final String bengkelId;
  final String vehicleId;
  final String serviceCategory;
  final DateTime bookingDate;
  final String bookingTime;
  final String status;
  final String? complaint;
  final DateTime createdAt;

  // Joined data
  final String? bengkelName;
  final String? vehicleName;
  final String? vehiclePoliceNumber;

  BookingModel({
    required this.id,
    required this.customerId,
    required this.bengkelId,
    required this.vehicleId,
    required this.serviceCategory,
    required this.bookingDate,
    required this.bookingTime,
    required this.status,
    this.complaint,
    required this.createdAt,
    this.bengkelName,
    this.vehicleName,
    this.vehiclePoliceNumber,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] ?? '',
      customerId: json['customer_id'] ?? '',
      bengkelId: json['bengkel_id'] ?? '',
      vehicleId: json['vehicle_id'] ?? '',
      serviceCategory: json['service_category'] ?? '',
      bookingDate: DateTime.tryParse(json['booking_date'] ?? '') ?? DateTime.now(),
      bookingTime: json['booking_time'] ?? '',
      status: json['status'] ?? 'Menunggu Konfirmasi',
      complaint: json['complaint'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      bengkelName: json['bengkels']?['name'],
      vehicleName: json['customer_vehicles']?['brand'] != null 
          ? '${json['customer_vehicles']?['brand']} ${json['customer_vehicles']?['model']}'
          : null,
      vehiclePoliceNumber: json['customer_vehicles']?['police_number'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customer_id': customerId,
      'bengkel_id': bengkelId,
      'vehicle_id': vehicleId,
      'service_category': serviceCategory,
      'booking_date': bookingDate.toIso8601String().split('T').first,
      'booking_time': bookingTime,
      'status': status,
      'complaint': complaint,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
