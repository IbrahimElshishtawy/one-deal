import {
  CancellationRequestStatus,
  OrderPaymentStatus,
  OrderStatus,
} from '@prisma/client';

/**
 * Authoritative Order State Machine
 * Matches: system desigen/mermaid-diagram (2).png & (3).png
 */
export const ORDER_STATUS_TRANSITIONS: Record<OrderStatus, readonly OrderStatus[]> = {
  PENDING_SELLER: ['CONFIRMED', 'REJECTED', 'CANCELLED'],
  CONFIRMED: ['PROCESSING', 'CANCELLED'],
  PROCESSING: ['READY_FOR_SHIPMENT', 'CANCELLED'],
  READY_FOR_SHIPMENT: ['SHIPPED', 'CANCELLED'],
  SHIPPED: ['DELIVERED', 'DISPUTED'],
  DELIVERED: ['COMPLETED', 'DISPUTED'],
  COMPLETED: ['DISPUTED'],
  DISPUTED: ['COMPLETED', 'CANCELLED'],
  REJECTED: [],
  CANCELLED: [],
};

/**
 * Authoritative Payment State Machine
 * Matches: system desigen/mermaid-diagram (4).png & (5).png
 */
export const PAYMENT_STATUS_TRANSITIONS: Record<
  OrderPaymentStatus,
  readonly OrderPaymentStatus[]
> = {
  PENDING: ['AWAITING_VERIFICATION', 'PROCESSING', 'EXPIRED'],
  AWAITING_VERIFICATION: ['PAID', 'FAILED'],
  PROCESSING: ['PAID', 'FAILED', 'EXPIRED'],
  PAID: ['REFUND_PENDING'],
  FAILED: [],
  EXPIRED: [],
  REFUND_PENDING: ['REFUNDED', 'PARTIALLY_REFUNDED'],
  REFUNDED: [],
  PARTIALLY_REFUNDED: [],
};

/**
 * Authoritative Cancellation / Refund Request State Machine
 * Matches: system desigen/mermaid-diagram (6).png
 */
export const CANCELLATION_STATUS_TRANSITIONS: Record<
  CancellationRequestStatus,
  readonly CancellationRequestStatus[]
> = {
  REQUESTED: ['APPROVED', 'REJECTED'],
  APPROVED: ['EXECUTED', 'REJECTED'],
  EXECUTED: [],
  REJECTED: [],
};

export type CancellationEligibility =
  | 'DIRECT_ALLOWED'
  | 'REQUEST_REVIEW'
  | 'EXCEPTIONAL_REVIEW'
  | 'RETURN_OR_DISPUTE_ONLY'
  | 'NOT_ALLOWED';

/**
 * Cancellation Rules 2.4 — Policy depends on current OrderStatus
 * Matches: system desigen/image copy 2.png
 */
export const ORDER_CANCELLATION_POLICY: Record<
  OrderStatus,
  CancellationEligibility
> = {
  PENDING_SELLER: 'DIRECT_ALLOWED',
  CONFIRMED: 'REQUEST_REVIEW',
  PROCESSING: 'REQUEST_REVIEW',
  READY_FOR_SHIPMENT: 'EXCEPTIONAL_REVIEW',
  SHIPPED: 'RETURN_OR_DISPUTE_ONLY',
  DELIVERED: 'RETURN_OR_DISPUTE_ONLY',
  COMPLETED: 'RETURN_OR_DISPUTE_ONLY',
  DISPUTED: 'EXCEPTIONAL_REVIEW',
  REJECTED: 'NOT_ALLOWED',
  CANCELLED: 'NOT_ALLOWED',
};

export function canTransitionOrderStatus(
  from: OrderStatus,
  to: OrderStatus,
): boolean {
  return ORDER_STATUS_TRANSITIONS[from]?.includes(to) ?? false;
}

export function canTransitionPaymentStatus(
  from: OrderPaymentStatus,
  to: OrderPaymentStatus,
): boolean {
  return PAYMENT_STATUS_TRANSITIONS[from]?.includes(to) ?? false;
}

export function canTransitionCancellationStatus(
  from: CancellationRequestStatus,
  to: CancellationRequestStatus,
): boolean {
  return CANCELLATION_STATUS_TRANSITIONS[from]?.includes(to) ?? false;
}

export function getCancellationEligibility(
  status: OrderStatus,
): CancellationEligibility {
  return ORDER_CANCELLATION_POLICY[status] ?? 'NOT_ALLOWED';
}
