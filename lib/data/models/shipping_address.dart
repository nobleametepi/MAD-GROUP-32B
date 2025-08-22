class ShippingAddressModel {
  final String id;
  final String fullName;
  final String address;
  final String city;
  final String phoneNumber;
  final bool isDefault;
  final DateTime createdAt;

  ShippingAddressModel({
    required this.id,
    required this.fullName,
    required this.address,
    required this.city,
    required this.phoneNumber,
    this.isDefault = false,
    required this.createdAt,
  });

  factory ShippingAddressModel.fromMap(Map<String, dynamic> map, String id) {
    return ShippingAddressModel(
      id: id,
      fullName: map['fullName'] ?? '',
      address: map['address'] ?? '',
      city: map['city'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      isDefault: map['isDefault'] ?? false,
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'address': address,
      'city': city,
      'phoneNumber': phoneNumber,
      'isDefault': isDefault,
      'createdAt': createdAt,
    };
  }

  ShippingAddressModel copyWith({
    String? id,
    String? fullName,
    String? address,
    String? city,
    String? phoneNumber,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return ShippingAddressModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      address: address ?? this.address,
      city: city ?? this.city,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get formattedAddress {
    return '$fullName\n$address, $city\nPhone: $phoneNumber';
  }
}
