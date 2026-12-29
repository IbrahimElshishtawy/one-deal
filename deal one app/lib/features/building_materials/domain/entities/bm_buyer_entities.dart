import 'package:flutter/foundation.dart';

@immutable
class BmProjectLocation {
  final String id;
  final String title;
  final String governorate;
  final String city;
  final String address;
  final String contactName;
  final String contactPhone;
  final String notes;
  final bool isDefault;

  const BmProjectLocation({
    required this.id,
    required this.title,
    required this.governorate,
    required this.city,
    required this.address,
    this.contactName = '',
    this.contactPhone = '',
    this.notes = '',
    this.isDefault = false,
  });

  BmProjectLocation copyWith({
    String? id,
    String? title,
    String? governorate,
    String? city,
    String? address,
    String? contactName,
    String? contactPhone,
    String? notes,
    bool? isDefault,
  }) {
    return BmProjectLocation(
      id: id ?? this.id,
      title: title ?? this.title,
      governorate: governorate ?? this.governorate,
      city: city ?? this.city,
      address: address ?? this.address,
      contactName: contactName ?? this.contactName,
      contactPhone: contactPhone ?? this.contactPhone,
      notes: notes ?? this.notes,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'governorate': governorate,
    'city': city,
    'address': address,
    'contactName': contactName,
    'contactPhone': contactPhone,
    'notes': notes,
    'isDefault': isDefault,
  };

  factory BmProjectLocation.fromJson(Map<String, dynamic> json) {
    return BmProjectLocation(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      governorate: '${json['governorate'] ?? ''}',
      city: '${json['city'] ?? ''}',
      address: '${json['address'] ?? ''}',
      contactName: '${json['contactName'] ?? ''}',
      contactPhone: '${json['contactPhone'] ?? ''}',
      notes: '${json['notes'] ?? ''}',
      isDefault: json['isDefault'] == true,
    );
  }
}

@immutable
class BmBoqLineItem {
  final String id;
  final String name;
  final String category;
  final String unit;
  final double quantity;
  final double estimatedUnitPrice;
  final String notes;

  const BmBoqLineItem({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.quantity,
    required this.estimatedUnitPrice,
    this.notes = '',
  });

  double get lineTotal => quantity * estimatedUnitPrice;

  BmBoqLineItem copyWith({
    String? id,
    String? name,
    String? category,
    String? unit,
    double? quantity,
    double? estimatedUnitPrice,
    String? notes,
  }) {
    return BmBoqLineItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      estimatedUnitPrice: estimatedUnitPrice ?? this.estimatedUnitPrice,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'unit': unit,
    'quantity': quantity,
    'estimatedUnitPrice': estimatedUnitPrice,
    'notes': notes,
  };

  factory BmBoqLineItem.fromJson(Map<String, dynamic> json) {
    return BmBoqLineItem(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      category: '${json['category'] ?? 'مواد أساسية'}',
      unit: '${json['unit'] ?? 'طن'}',
      quantity: (json['quantity'] is num)
          ? (json['quantity'] as num).toDouble()
          : double.tryParse('${json['quantity'] ?? 1}') ?? 1,
      estimatedUnitPrice: (json['estimatedUnitPrice'] is num)
          ? (json['estimatedUnitPrice'] as num).toDouble()
          : double.tryParse('${json['estimatedUnitPrice'] ?? 0}') ?? 0,
      notes: '${json['notes'] ?? ''}',
    );
  }
}

@immutable
class BmProjectBudgetTarget {
  final String projectId;
  final String projectTitle;
  final double allocatedBudget;
  final String currency;

  const BmProjectBudgetTarget({
    required this.projectId,
    required this.projectTitle,
    required this.allocatedBudget,
    this.currency = 'EGP',
  });

  Map<String, dynamic> toJson() => {
    'projectId': projectId,
    'projectTitle': projectTitle,
    'allocatedBudget': allocatedBudget,
    'currency': currency,
  };

  factory BmProjectBudgetTarget.fromJson(Map<String, dynamic> json) {
    return BmProjectBudgetTarget(
      projectId: '${json['projectId'] ?? ''}',
      projectTitle: '${json['projectTitle'] ?? ''}',
      allocatedBudget: (json['allocatedBudget'] is num)
          ? (json['allocatedBudget'] as num).toDouble()
          : double.tryParse('${json['allocatedBudget'] ?? 0}') ?? 0,
      currency: '${json['currency'] ?? 'EGP'}',
    );
  }
}

@immutable
class BmMarketPriceEntry {
  final String key;
  final String nameAr;
  final String nameEn;
  final double price;
  final String unitAr;
  final String unitEn;
  final String currency;
  final double changePercent;
  final String trend;
  final String updatedAt;

  const BmMarketPriceEntry({
    required this.key,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    required this.unitAr,
    required this.unitEn,
    this.currency = 'EGP',
    this.changePercent = 0,
    this.trend = 'stable',
    this.updatedAt = '',
  });

  factory BmMarketPriceEntry.fromJson(Map<String, dynamic> json) {
    return BmMarketPriceEntry(
      key: '${json['key'] ?? ''}',
      nameAr: '${json['nameAr'] ?? json['name'] ?? ''}',
      nameEn: '${json['nameEn'] ?? json['name'] ?? ''}',
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse('${json['price'] ?? 0}') ?? 0,
      unitAr: '${json['unitAr'] ?? 'ج/وحدة'}',
      unitEn: '${json['unitEn'] ?? 'EGP/Unit'}',
      currency: '${json['currency'] ?? 'EGP'}',
      changePercent: (json['changePercent'] is num)
          ? (json['changePercent'] as num).toDouble()
          : double.tryParse('${json['changePercent'] ?? 0}') ?? 0,
      trend: '${json['trend'] ?? 'stable'}',
      updatedAt: '${json['updatedAt'] ?? ''}',
    );
  }
}

@immutable
class BmPriceHistorySnapshot {
  final String recordedAt;
  final List<BmMarketPriceEntry> items;

  const BmPriceHistorySnapshot({
    required this.recordedAt,
    required this.items,
  });

  factory BmPriceHistorySnapshot.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] is List ? json['items'] as List : const [];
    return BmPriceHistorySnapshot(
      recordedAt: '${json['recordedAt'] ?? ''}',
      items: rawItems
          .whereType<Map>()
          .map(
            (e) => BmMarketPriceEntry.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

@immutable
class BmSectionSettings {
  final String defaultUnit;
  final String currency;
  final String defaultGovernorate;
  final bool autoCompareQuotes;
  final bool showVatInclusive;
  final bool compactCards;

  const BmSectionSettings({
    this.defaultUnit = 'طن',
    this.currency = 'EGP',
    this.defaultGovernorate = 'القاهرة',
    this.autoCompareQuotes = true,
    this.showVatInclusive = true,
    this.compactCards = false,
  });

  BmSectionSettings copyWith({
    String? defaultUnit,
    String? currency,
    String? defaultGovernorate,
    bool? autoCompareQuotes,
    bool? showVatInclusive,
    bool? compactCards,
  }) {
    return BmSectionSettings(
      defaultUnit: defaultUnit ?? this.defaultUnit,
      currency: currency ?? this.currency,
      defaultGovernorate: defaultGovernorate ?? this.defaultGovernorate,
      autoCompareQuotes: autoCompareQuotes ?? this.autoCompareQuotes,
      showVatInclusive: showVatInclusive ?? this.showVatInclusive,
      compactCards: compactCards ?? this.compactCards,
    );
  }

  Map<String, dynamic> toJson() => {
    'defaultUnit': defaultUnit,
    'currency': currency,
    'defaultGovernorate': defaultGovernorate,
    'autoCompareQuotes': autoCompareQuotes,
    'showVatInclusive': showVatInclusive,
    'compactCards': compactCards,
  };

  factory BmSectionSettings.fromJson(Map<String, dynamic> json) {
    return BmSectionSettings(
      defaultUnit: '${json['defaultUnit'] ?? 'طن'}',
      currency: '${json['currency'] ?? 'EGP'}',
      defaultGovernorate: '${json['defaultGovernorate'] ?? 'القاهرة'}',
      autoCompareQuotes: json['autoCompareQuotes'] != false,
      showVatInclusive: json['showVatInclusive'] != false,
      compactCards: json['compactCards'] == true,
    );
  }
}

@immutable
class BmNotificationPrefs {
  final bool pushEnabled;
  final bool emailEnabled;
  final bool smsEnabled;
  final bool rfqQuotes;
  final bool orderUpdates;
  final bool priceAlerts;

  const BmNotificationPrefs({
    this.pushEnabled = true,
    this.emailEnabled = true,
    this.smsEnabled = false,
    this.rfqQuotes = true,
    this.orderUpdates = true,
    this.priceAlerts = true,
  });

  BmNotificationPrefs copyWith({
    bool? pushEnabled,
    bool? emailEnabled,
    bool? smsEnabled,
    bool? rfqQuotes,
    bool? orderUpdates,
    bool? priceAlerts,
  }) {
    return BmNotificationPrefs(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      smsEnabled: smsEnabled ?? this.smsEnabled,
      rfqQuotes: rfqQuotes ?? this.rfqQuotes,
      orderUpdates: orderUpdates ?? this.orderUpdates,
      priceAlerts: priceAlerts ?? this.priceAlerts,
    );
  }

  Map<String, dynamic> toJson() => {
    'pushEnabled': pushEnabled,
    'emailEnabled': emailEnabled,
    'inAppEnabled': !smsEnabled || pushEnabled,
    'newInteraction': rfqQuotes,
    'appointmentUpdates': orderUpdates,
    'promotionalNotifications': priceAlerts,
  };

  factory BmNotificationPrefs.fromJson(Map<String, dynamic> json) {
    return BmNotificationPrefs(
      pushEnabled: json['pushEnabled'] != false,
      emailEnabled: json['emailEnabled'] != false,
      smsEnabled: json['inAppEnabled'] == false,
      rfqQuotes: (json['newInteraction'] ?? json['rfqQuotes']) != false,
      orderUpdates: (json['appointmentUpdates'] ?? json['orderUpdates']) != false,
      priceAlerts:
          (json['promotionalNotifications'] ?? json['priceAlerts']) != false,
    );
  }
}

@immutable
class BmPurchaseRequestItem {
  final String id;
  final String listingId;
  final String title;
  final String status;
  final double? offeredPrice;
  final String currency;
  final int quantity;
  final String notes;
  final String createdAt;

  const BmPurchaseRequestItem({
    required this.id,
    required this.listingId,
    required this.title,
    required this.status,
    this.offeredPrice,
    this.currency = 'EGP',
    this.quantity = 1,
    this.notes = '',
    this.createdAt = '',
  });

  factory BmPurchaseRequestItem.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map
        ? Map<String, dynamic>.from(json['listing'] as Map)
        : const <String, dynamic>{};
    return BmPurchaseRequestItem(
      id: '${json['id'] ?? ''}',
      listingId: '${json['listingId'] ?? listing['id'] ?? ''}',
      title:
          '${json['title'] ?? listing['titleAr'] ?? listing['title'] ?? 'طلب شراء'}',
      status: '${json['status'] ?? 'PENDING'}',
      offeredPrice: (json['offeredPrice'] is num)
          ? (json['offeredPrice'] as num).toDouble()
          : (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : null,
      currency: '${json['currency'] ?? 'EGP'}',
      quantity: (json['quantity'] is num) ? (json['quantity'] as num).toInt() : 1,
      notes: '${json['message'] ?? json['notes'] ?? ''}',
      createdAt: '${json['createdAt'] ?? ''}',
    );
  }
}

@immutable
class BmSupportFaq {
  final String id;
  final String question;
  final String answer;
  final String category;

  const BmSupportFaq({
    required this.id,
    required this.question,
    required this.answer,
    this.category = 'عام',
  });

  factory BmSupportFaq.fromJson(Map<String, dynamic> json) {
    return BmSupportFaq(
      id: '${json['id'] ?? ''}',
      question: '${json['questionAr'] ?? json['question'] ?? ''}',
      answer: '${json['answerAr'] ?? json['answer'] ?? ''}',
      category: '${json['category'] ?? 'عام'}',
    );
  }
}

@immutable
class BmSupportTicketItem {
  final String id;
  final String subject;
  final String status;
  final String priority;
  final String createdAt;

  const BmSupportTicketItem({
    required this.id,
    required this.subject,
    required this.status,
    this.priority = 'NORMAL',
    this.createdAt = '',
  });

  factory BmSupportTicketItem.fromJson(Map<String, dynamic> json) {
    return BmSupportTicketItem(
      id: '${json['id'] ?? ''}',
      subject: '${json['subject'] ?? ''}',
      status: '${json['status'] ?? 'OPEN'}',
      priority: '${json['priority'] ?? 'NORMAL'}',
      createdAt: '${json['createdAt'] ?? ''}',
    );
  }
}
