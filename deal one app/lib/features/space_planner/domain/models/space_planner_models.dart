class RoomElementModel {
  final String id;
  final String? listingId;
  final String objectType;
  final String label;
  final double posXCm;
  final double posYCm;
  final double widthCm;
  final double depthCm;
  final double rotationDeg;
  final int layerOrder;
  final bool isEstimated;

  const RoomElementModel({
    required this.id,
    this.listingId,
    required this.objectType,
    required this.label,
    required this.posXCm,
    required this.posYCm,
    required this.widthCm,
    required this.depthCm,
    this.rotationDeg = 0,
    this.layerOrder = 0,
    this.isEstimated = true,
  });

  RoomElementModel copyWith({
    double? posXCm,
    double? posYCm,
    double? widthCm,
    double? depthCm,
    double? rotationDeg,
    int? layerOrder,
  }) {
    return RoomElementModel(
      id: id,
      listingId: listingId,
      objectType: objectType,
      label: label,
      posXCm: posXCm ?? this.posXCm,
      posYCm: posYCm ?? this.posYCm,
      widthCm: widthCm ?? this.widthCm,
      depthCm: depthCm ?? this.depthCm,
      rotationDeg: rotationDeg ?? this.rotationDeg,
      layerOrder: layerOrder ?? this.layerOrder,
      isEstimated: isEstimated,
    );
  }

  Map<String, dynamic> toJson() => {
        if (listingId != null) 'listingId': listingId,
        'objectType': objectType,
        'label': label,
        'posXCm': posXCm,
        'posYCm': posYCm,
        'widthCm': widthCm,
        'depthCm': depthCm,
        'rotationDeg': rotationDeg,
        'layerOrder': layerOrder,
        'isEstimated': isEstimated,
      };

  factory RoomElementModel.fromJson(Map<String, dynamic> json) {
    return RoomElementModel(
      id: (json['id'] ?? '').toString(),
      listingId: json['listingId']?.toString(),
      objectType: (json['objectType'] ?? 'FURNITURE').toString(),
      label: (json['label'] ?? '').toString(),
      posXCm: _toDouble(json['posXCm'], 50),
      posYCm: _toDouble(json['posYCm'], 50),
      widthCm: _toDouble(json['widthCm'], 100),
      depthCm: _toDouble(json['depthCm'], 80),
      rotationDeg: _toDouble(json['rotationDeg'], 0),
      layerOrder: (json['layerOrder'] is num) ? (json['layerOrder'] as num).toInt() : 0,
      isEstimated: json['isEstimated'] == true,
    );
  }

  static double _toDouble(dynamic v, double fallback) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? fallback;
  }
}

class RoomLayoutModel {
  final String id;
  final int version;
  final int gridSizeCm;
  final DateTime? lastSavedAt;
  final List<RoomElementModel> elements;

  const RoomLayoutModel({
    required this.id,
    required this.version,
    this.gridSizeCm = 10,
    this.lastSavedAt,
    required this.elements,
  });

  factory RoomLayoutModel.fromJson(Map<String, dynamic> json) {
    final raw = json['elements'] is List ? json['elements'] as List : const [];
    return RoomLayoutModel(
      id: (json['id'] ?? '').toString(),
      version: (json['version'] is num) ? (json['version'] as num).toInt() : 1,
      gridSizeCm: (json['gridSizeCm'] is num) ? (json['gridSizeCm'] as num).toInt() : 10,
      lastSavedAt: json['lastSavedAt'] != null
          ? DateTime.tryParse(json['lastSavedAt'].toString())
          : null,
      elements: raw
          .whereType<Map>()
          .map((e) => RoomElementModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class SpaceRoomModel {
  final String id;
  final String name;
  final String roomType;
  final String shape;
  final double widthCm;
  final double lengthCm;
  final String displayUnit;
  final RoomLayoutModel? layout;

  const SpaceRoomModel({
    required this.id,
    required this.name,
    required this.roomType,
    required this.shape,
    required this.widthCm,
    required this.lengthCm,
    this.displayUnit = 'M',
    this.layout,
  });

  factory SpaceRoomModel.fromJson(Map<String, dynamic> json) {
    return SpaceRoomModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      roomType: (json['roomType'] ?? 'LIVING_ROOM').toString(),
      shape: (json['shape'] ?? 'RECTANGLE').toString(),
      widthCm: RoomElementModel._toDouble(json['widthCm'], 400),
      lengthCm: RoomElementModel._toDouble(json['lengthCm'], 500),
      displayUnit: (json['displayUnit'] ?? 'M').toString(),
      layout: json['layout'] is Map
          ? RoomLayoutModel.fromJson(Map<String, dynamic>.from(json['layout'] as Map))
          : null,
    );
  }
}

class SpaceProjectModel {
  final String id;
  final String name;
  final String? description;
  final String roomType;
  final String? coverImageUrl;
  final String? designStyle;
  final double? budgetMin;
  final double? budgetMax;
  final String budgetCurrency;
  final String status;
  final int completionPercent;
  final int shoppingItemsCount;
  final List<SpaceRoomModel> rooms;

  const SpaceProjectModel({
    required this.id,
    required this.name,
    this.description,
    required this.roomType,
    this.coverImageUrl,
    this.designStyle,
    this.budgetMin,
    this.budgetMax,
    this.budgetCurrency = 'EGP',
    required this.status,
    required this.completionPercent,
    this.shoppingItemsCount = 0,
    required this.rooms,
  });

  factory SpaceProjectModel.fromJson(Map<String, dynamic> json) {
    final rawRooms = json['rooms'] is List ? json['rooms'] as List : const [];
    final countMap = json['_count'] is Map ? json['_count'] as Map : const {};
    return SpaceProjectModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      roomType: (json['roomType'] ?? 'LIVING_ROOM').toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      designStyle: json['designStyle']?.toString(),
      budgetMin: json['budgetMin'] != null
          ? RoomElementModel._toDouble(json['budgetMin'], 0)
          : null,
      budgetMax: json['budgetMax'] != null
          ? RoomElementModel._toDouble(json['budgetMax'], 0)
          : null,
      budgetCurrency: (json['budgetCurrency'] ?? 'EGP').toString(),
      status: (json['status'] ?? 'DRAFT').toString(),
      completionPercent: (json['completionPercent'] is num)
          ? (json['completionPercent'] as num).toInt()
          : 0,
      shoppingItemsCount: (countMap['shoppingItems'] is num)
          ? (countMap['shoppingItems'] as num).toInt()
          : 0,
      rooms: rawRooms
          .whereType<Map>()
          .map((e) => SpaceRoomModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
