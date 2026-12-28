class SavedDesignItemModel {
  final String id;
  final String? listingId;
  final String snapshotTitle;
  final String currentTitle;
  final double? snapshotPrice;
  final double? currentPrice;
  final String? snapshotImageUrl;
  final String? currentStoreName;
  final int quantity;
  final String availabilityStatus; // AVAILABLE | OUT_OF_STOCK | UNAVAILABLE

  const SavedDesignItemModel({
    required this.id,
    this.listingId,
    required this.snapshotTitle,
    required this.currentTitle,
    this.snapshotPrice,
    this.currentPrice,
    this.snapshotImageUrl,
    this.currentStoreName,
    required this.quantity,
    required this.availabilityStatus,
  });

  bool get isAvailable => availabilityStatus == 'AVAILABLE';

  factory SavedDesignItemModel.fromJson(Map<String, dynamic> json) {
    return SavedDesignItemModel(
      id: (json['id'] ?? '').toString(),
      listingId: json['listingId']?.toString(),
      snapshotTitle: (json['snapshotTitle'] ?? '').toString(),
      currentTitle:
          (json['currentTitle'] ?? json['snapshotTitle'] ?? '').toString(),
      snapshotPrice: _toDouble(json['snapshotPrice']),
      currentPrice: _toDouble(json['currentPrice']),
      snapshotImageUrl: json['snapshotImageUrl']?.toString(),
      currentStoreName:
          (json['currentStoreName'] ?? json['snapshotStore'])?.toString(),
      quantity: (json['quantity'] is num) ? (json['quantity'] as num).toInt() : 1,
      availabilityStatus: (json['availabilityStatus'] ?? 'UNAVAILABLE').toString(),
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}

class SavedDesignModel {
  final String id;
  final String title;
  final String? roomSlug;
  final String? description;
  final String? imageUrl;
  final bool isPublic;
  final String? shareToken;
  final String? notes;
  final DateTime? createdAt;
  final List<SavedDesignItemModel> items;

  const SavedDesignModel({
    required this.id,
    required this.title,
    this.roomSlug,
    this.description,
    this.imageUrl,
    required this.isPublic,
    this.shareToken,
    this.notes,
    this.createdAt,
    required this.items,
  });

  double get totalAvailablePrice => items
      .where((i) => i.isAvailable)
      .fold(0.0, (sum, i) => sum + ((i.currentPrice ?? i.snapshotPrice ?? 0) * i.quantity));

  factory SavedDesignModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] is List ? json['items'] as List : const [];
    return SavedDesignModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      roomSlug: json['roomSlug']?.toString(),
      description: json['description']?.toString(),
      imageUrl: json['imageUrl']?.toString(),
      isPublic: json['isPublic'] == true,
      shareToken: json['shareToken']?.toString(),
      notes: json['notes']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      items: rawItems
          .whereType<Map>()
          .map((e) => SavedDesignItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
