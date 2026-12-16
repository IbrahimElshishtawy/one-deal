class OrderAddressInput {
  final String recipientName;
  final String recipientPhone;
  final String governorate;
  final String city;
  final String? area;
  final String streetAddress;
  final String? building;
  final String? floor;
  final String? apartment;
  final String? postalCode;
  final String? notes;

  const OrderAddressInput({
    required this.recipientName,
    required this.recipientPhone,
    required this.governorate,
    required this.city,
    required this.streetAddress,
    this.area,
    this.building,
    this.floor,
    this.apartment,
    this.postalCode,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
    'recipientName': recipientName.trim(),
    'recipientPhone': recipientPhone.trim(),
    'governorate': governorate.trim(),
    'city': city.trim(),
    if (area != null && area!.trim().isNotEmpty) 'area': area!.trim(),
    'streetAddress': streetAddress.trim(),
    if (building != null && building!.trim().isNotEmpty)
      'building': building!.trim(),
    if (floor != null && floor!.trim().isNotEmpty) 'floor': floor!.trim(),
    if (apartment != null && apartment!.trim().isNotEmpty)
      'apartment': apartment!.trim(),
    if (postalCode != null && postalCode!.trim().isNotEmpty)
      'postalCode': postalCode!.trim(),
    if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
  };
}

class OrderItemEntity {
  final String id;
  final String listingId;
  final String titleSnapshot;
  final String unitPriceSnapshot;
  final int quantity;
  final String lineTotalAmount;
  final String currency;

  const OrderItemEntity({
    required this.id,
    required this.listingId,
    required this.titleSnapshot,
    required this.unitPriceSnapshot,
    required this.quantity,
    required this.lineTotalAmount,
    required this.currency,
  });

  factory OrderItemEntity.fromJson(Map<String, dynamic> json) {
    return OrderItemEntity(
      id: (json['id'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      titleSnapshot: (json['titleSnapshot'] ?? '').toString(),
      unitPriceSnapshot: (json['unitPriceSnapshot'] ?? '0').toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      lineTotalAmount: (json['lineTotalAmount'] ?? '0').toString(),
      currency: (json['currency'] ?? 'EGP').toString(),
    );
  }
}

class OrderPaymentEntity {
  final String id;
  final String paymentSessionId;
  final String method;
  final String status;
  final String amount;
  final String currency;

  const OrderPaymentEntity({
    required this.id,
    required this.paymentSessionId,
    required this.method,
    required this.status,
    required this.amount,
    required this.currency,
  });

  factory OrderPaymentEntity.fromJson(Map<String, dynamic> json) {
    return OrderPaymentEntity(
      id: (json['id'] ?? '').toString(),
      paymentSessionId: (json['paymentSessionId'] ?? '').toString(),
      method: (json['method'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      amount: (json['amount'] ?? '0').toString(),
      currency: (json['currency'] ?? 'EGP').toString(),
    );
  }
}

class OrderEntity {
  final String id;
  final String orderNumber;
  final String buyerUserId;
  final String sellerAccountId;
  final String status;
  final String paymentStatus;
  final String paymentMethod;
  final String shippingOwner;
  final String subtotalAmount;
  final String shippingAmount;
  final String totalAmount;
  final String currency;
  final bool isHeld;
  final DateTime? createdAt;
  final List<OrderItemEntity> items;
  final List<OrderPaymentEntity> payments;

  const OrderEntity({
    required this.id,
    required this.orderNumber,
    required this.buyerUserId,
    required this.sellerAccountId,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.shippingOwner,
    required this.subtotalAmount,
    required this.shippingAmount,
    required this.totalAmount,
    required this.currency,
    required this.isHeld,
    required this.items,
    required this.payments,
    this.createdAt,
  });

  bool get canBuyerRequestCancellation => const {
    'PENDING_SELLER',
    'CONFIRMED',
    'PROCESSING',
    'READY_FOR_SHIPMENT',
  }.contains(status);

  bool get canSubmitTransferProof =>
      (paymentMethod == 'BANK_TRANSFER' ||
          paymentMethod == 'WALLET_TRANSFER') &&
      paymentStatus == 'PENDING';

  factory OrderEntity.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    final rawPayments = (json['payments'] as List?) ?? const [];
    return OrderEntity(
      id: (json['id'] ?? '').toString(),
      orderNumber: (json['orderNumber'] ?? '').toString(),
      buyerUserId: (json['buyerUserId'] ?? '').toString(),
      sellerAccountId: (json['sellerAccountId'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING_SELLER').toString(),
      paymentStatus: (json['paymentStatus'] ?? 'PENDING').toString(),
      paymentMethod: (json['paymentMethod'] ?? '').toString(),
      shippingOwner: (json['shippingOwner'] ?? 'SELLER').toString(),
      subtotalAmount: (json['subtotalAmount'] ?? '0').toString(),
      shippingAmount: (json['shippingAmount'] ?? '0').toString(),
      totalAmount: (json['totalAmount'] ?? '0').toString(),
      currency: (json['currency'] ?? 'EGP').toString(),
      isHeld: json['isHeld'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      items: rawItems
          .whereType<Map>()
          .map((e) => OrderItemEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      payments: rawPayments
          .whereType<Map>()
          .map((e) => OrderPaymentEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CheckoutResult {
  final bool idempotentReplay;
  final String checkoutAttemptId;
  final OrderEntity order;

  const CheckoutResult({
    required this.idempotentReplay,
    required this.checkoutAttemptId,
    required this.order,
  });

  factory CheckoutResult.fromJson(Map<String, dynamic> json) {
    final orderMap = json['order'] is Map
        ? Map<String, dynamic>.from(json['order'] as Map)
        : const <String, dynamic>{};
    return CheckoutResult(
      idempotentReplay: json['idempotentReplay'] == true,
      checkoutAttemptId: (json['checkoutAttemptId'] ?? '').toString(),
      order: OrderEntity.fromJson(orderMap),
    );
  }
}
