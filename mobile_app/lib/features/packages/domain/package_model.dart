class PackageModel {

  const PackageModel({
    required this.id,
    required this.name,
    required this.speedLabel,
    required this.monthlyPricePkr,
    this.description,
    required this.isArchived,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
    this.activeSubscriberCount = 0,
  });
  factory PackageModel.fromJson(Map<String, dynamic> json) {
    var subscriberCount = 0;
    final Object? customersObj = json['customers'];
    if (customersObj != null) {
      if (customersObj is List<dynamic>) {
        if (customersObj.isNotEmpty &&
            customersObj.first is Map<String, dynamic> &&
            (customersObj.first as Map<String, dynamic>)['count'] != null) {
          final countVal = (customersObj.first as Map<String, dynamic>)['count'];
          subscriberCount = countVal is int
              ? countVal
              : int.tryParse(countVal.toString()) ?? 0;
        } else {
          subscriberCount = customersObj.length;
        }
      } else if (customersObj is Map<String, dynamic>) {
        if (customersObj['count'] != null) {
          final countVal = customersObj['count'];
          subscriberCount = countVal is int
              ? countVal
              : int.tryParse(countVal.toString()) ?? 0;
        }
      }
    } else if (json['active_subscriber_count'] != null) {
      final activeCountVal = json['active_subscriber_count'];
      subscriberCount = activeCountVal is int
          ? activeCountVal
          : int.tryParse(activeCountVal.toString()) ?? 0;
    }

    return PackageModel(
      id: json['id'] as String,
      name: json['name'] as String,
      speedLabel: json['speed_label'] as String,
      monthlyPricePkr: json['monthly_price_pkr'] is int
          ? json['monthly_price_pkr'] as int
          : int.tryParse(json['monthly_price_pkr'].toString()) ?? 0,
      description: json['description'] as String?,
      isArchived: json['is_archived'] as bool? ?? false,
      deletedAt: json['deleted_at'] != null
          ? DateTime.tryParse(json['deleted_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      activeSubscriberCount: subscriberCount,
    );
  }

  final String id;
  final String name;
  final String speedLabel;
  final int monthlyPricePkr;
  final String? description;
  final bool isArchived;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int activeSubscriberCount;

  Map<String, dynamic> toInsertJson() => {
        'name': name,
        'speed_label': speedLabel,
        'monthly_price_pkr': monthlyPricePkr,
        if (description != null) 'description': description,
        'is_archived': isArchived,
      };

  Map<String, dynamic> toUpdateJson() => {
        'name': name,
        'speed_label': speedLabel,
        'monthly_price_pkr': monthlyPricePkr,
        'description': description,
        'is_archived': isArchived,
        'updated_at': DateTime.now().toIso8601String(),
      };

  PackageModel copyWith({
    String? id,
    String? name,
    String? speedLabel,
    int? monthlyPricePkr,
    String? description,
    bool? isArchived,
    DateTime? deletedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? activeSubscriberCount,
  }) =>
      PackageModel(
        id: id ?? this.id,
        name: name ?? this.name,
        speedLabel: speedLabel ?? this.speedLabel,
        monthlyPricePkr: monthlyPricePkr ?? this.monthlyPricePkr,
        description: description ?? this.description,
        isArchived: isArchived ?? this.isArchived,
        deletedAt: deletedAt ?? this.deletedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        activeSubscriberCount:
            activeSubscriberCount ?? this.activeSubscriberCount,
      );
}
