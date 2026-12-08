export enum PropertyViewingType {
  PHYSICAL = 'PHYSICAL',
  LIVE_VIDEO = 'LIVE_VIDEO',
  VIRTUAL_TOUR = 'VIRTUAL_TOUR',
}

export enum PropertyViewingStatus {
  SCHEDULED = 'SCHEDULED',
  LIVE = 'LIVE',
  COMPLETED = 'COMPLETED',
  CANCELLED = 'CANCELLED',
  SUSPENDED = 'SUSPENDED',
}

export enum PropertyViewingBookingStatus {
  CONFIRMED = 'CONFIRMED',
  CANCELLED = 'CANCELLED',
  ATTENDED = 'ATTENDED',
  NO_SHOW = 'NO_SHOW',
}

export enum PropertyViewingReportReason {
  MISLEADING = 'misleading',
  SPAM = 'spam',
  UNAVAILABLE_PROPERTY = 'unavailable_property',
  INAPPROPRIATE = 'inappropriate',
  SCAM = 'scam',
  OTHER = 'other',
}

export enum PropertyViewingReportStatus {
  OPEN = 'OPEN',
  RESOLVED = 'RESOLVED',
  DISMISSED = 'DISMISSED',
}

export enum ViewingTimeframeFilter {
  ALL = 'all',
  UPCOMING = 'upcoming',
  TODAY = 'today',
  COMPLETED = 'completed',
  CANCELLED = 'cancelled',
}

export enum ViewingSortOption {
  SOONEST = 'soonest',
  NEWEST = 'newest',
  PRICE_ASC = 'price_asc',
  PRICE_DESC = 'price_desc',
  SLOTS_DESC = 'slots_desc',
}
