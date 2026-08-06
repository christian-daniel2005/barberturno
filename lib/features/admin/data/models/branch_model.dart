class BranchModel {
  final String id;
  final String name;
  final String address;
  final String phone;
  final bool isActive;

  BranchModel({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    this.isActive = true,
  });

  factory BranchModel.fromFirestore(Map<String, dynamic> data, String id) {
    return BranchModel(
      id: id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      phone: data['phone'] ?? '',
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'address': address,
      'phone': phone,
      'isActive': isActive,
    };
  }
}
