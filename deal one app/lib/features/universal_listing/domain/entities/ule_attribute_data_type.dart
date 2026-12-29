/// Exact mirror of Backend `UleAttributeDataType` enum (15 types).
enum UleAttributeDataType {
  text('TEXT'),
  longText('LONG_TEXT'),
  number('NUMBER'),
  decimal('DECIMAL'),
  boolean('BOOLEAN'),
  singleSelect('SINGLE_SELECT'),
  multiSelect('MULTI_SELECT'),
  date('DATE'),
  dateRange('DATE_RANGE'),
  measurement('MEASUREMENT'),
  dimensions('DIMENSIONS'),
  location('LOCATION'),
  file('FILE'),
  image('IMAGE'),
  url('URL');

  const UleAttributeDataType(this.apiValue);
  final String apiValue;

  static UleAttributeDataType fromApi(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase();
    for (final value in UleAttributeDataType.values) {
      if (value.apiValue == normalized) return value;
    }
    return UleAttributeDataType.text;
  }
}

/// Exact mirror of Backend `UleActionType` enum (10 types).
enum UleActionType {
  directPurchase('DIRECT_PURCHASE'),
  requestQuote('REQUEST_QUOTE'),
  reservation('RESERVATION'),
  installmentPurchase('INSTALLMENT_PURCHASE'),
  negotiation('NEGOTIATION'),
  counterOffer('COUNTER_OFFER'),
  rentalRequest('RENTAL_REQUEST'),
  serviceBooking('SERVICE_BOOKING'),
  inspectionBooking('INSPECTION_BOOKING'),
  customPurchaseRequest('CUSTOM_PURCHASE_REQUEST'),
  unknown('UNKNOWN');

  const UleActionType(this.apiValue);
  final String apiValue;

  static UleActionType fromApi(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase();
    for (final value in UleActionType.values) {
      if (value.apiValue == normalized) return value;
    }
    return UleActionType.unknown;
  }
}
