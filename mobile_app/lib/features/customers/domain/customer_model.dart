class CustomerModel {

  const CustomerModel({
    required this.id,
    this.userId,
    this.packageId,
    required this.fullName,
    required this.phone,
    this.email,
    required this.addressArea,
    this.cnic,
    required this.connectionStatus,
    required this.billingDay,
    this.notes,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
    this.packageName,
    this.packageSpeedLabel,
    this.monthlyPricePkr,
  });
  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    String? pName;
    String? pSpeedLabel;
    int? pPrice;

    final Object? packagesObj = json['packages'];
    if (packagesObj != null) {
      if (packagesObj is Map<String, dynamic>) {
        pName = packagesObj['name'] as String?;
        pSpeedLabel = packagesObj['speed_label'] as String?;
        final priceVal = packagesObj['monthly_price_pkr'];
        if (priceVal != null) {
          pPrice = priceVal is int ? priceVal : int.tryParse(priceVal.toString());
        }
      } else if (packagesObj is List && packagesObj.isNotEmpty) {
        final pkgMap = packagesObj.first;
        if (pkgMap is Map<String, dynamic>) {
          pName = pkgMap['name'] as String?;
          pSpeedLabel = pkgMap['speed_label'] as String?;
          final priceVal = pkgMap['monthly_price_pkr'];
          if (priceVal != null) {
            pPrice = priceVal is int ? priceVal : int.tryParse(priceVal.toString());
          }
        }
      }
    }

    return CustomerModel(
      id: json['id'] as String? ?? '',
      userId: json['auth_user_id'] as String?,
      packageId: json['package_id'] as String?,
      fullName: json['full_name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      addressArea: json['address_area'] as String? ?? '',
      cnic: json['cnic'] as String?,
      connectionStatus: json['connection_status'] as String? ?? 'active',
      billingDay: json['billing_day'] is int
          ? json['billing_day'] as int
          : int.tryParse(json['billing_day']?.toString() ?? '5') ?? 5,
      notes: json['notes'] as String?,
      deletedAt: json['deleted_at'] != null
          ? DateTime.tryParse(json['deleted_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      packageName: pName,
      packageSpeedLabel: pSpeedLabel,
      monthlyPricePkr: pPrice,
    );
  }

  final String id;
  final String? userId;
  final String? packageId;
  final String fullName;
  final String phone;
  final String? email;
  final String addressArea;
  final String? cnic;
  final String connectionStatus;
  final int billingDay;
  final String? notes;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? packageName;
  final String? packageSpeedLabel;
  final int? monthlyPricePkr;

  bool get hasAppLogin => userId != null;

  CustomerModel copyWith({
    String? id,
    String? userId,
    String? packageId,
    String? fullName,
    String? phone,
    String? email,
    String? addressArea,
    String? cnic,
    String? connectionStatus,
    int? billingDay,
    String? notes,
    DateTime? deletedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? packageName,
    String? packageSpeedLabel,
    int? monthlyPricePkr,
  }) =>
      CustomerModel(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        packageId: packageId ?? this.packageId,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        addressArea: addressArea ?? this.addressArea,
        cnic: cnic ?? this.cnic,
        connectionStatus: connectionStatus ?? this.connectionStatus,
        billingDay: billingDay ?? this.billingDay,
        notes: notes ?? this.notes,
        deletedAt: deletedAt ?? this.deletedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        packageName: packageName ?? this.packageName,
        packageSpeedLabel: packageSpeedLabel ?? this.packageSpeedLabel,
        monthlyPricePkr: monthlyPricePkr ?? this.monthlyPricePkr,
      );
}
