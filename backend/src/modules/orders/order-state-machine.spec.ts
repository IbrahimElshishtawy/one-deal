import {
  canTransitionCancellationStatus,
  canTransitionOrderStatus,
  canTransitionPaymentStatus,
  getCancellationEligibility,
} from './order-state-machine';

describe('Commerce State Machines (Phase 5)', () => {
  describe('Order State Machine', () => {
    it('allows valid seller and fulfillment transitions', () => {
      expect(canTransitionOrderStatus('PENDING_SELLER', 'CONFIRMED')).toBe(true);
      expect(canTransitionOrderStatus('PENDING_SELLER', 'REJECTED')).toBe(true);
      expect(canTransitionOrderStatus('PENDING_SELLER', 'CANCELLED')).toBe(true);
      expect(canTransitionOrderStatus('CONFIRMED', 'PROCESSING')).toBe(true);
      expect(canTransitionOrderStatus('PROCESSING', 'READY_FOR_SHIPMENT')).toBe(true);
      expect(canTransitionOrderStatus('READY_FOR_SHIPMENT', 'SHIPPED')).toBe(true);
      expect(canTransitionOrderStatus('SHIPPED', 'DELIVERED')).toBe(true);
      expect(canTransitionOrderStatus('DELIVERED', 'COMPLETED')).toBe(true);
      expect(canTransitionOrderStatus('COMPLETED', 'DISPUTED')).toBe(true);
      expect(canTransitionOrderStatus('DISPUTED', 'COMPLETED')).toBe(true);
      expect(canTransitionOrderStatus('DISPUTED', 'CANCELLED')).toBe(true);
    });

    it('rejects invalid or terminal transitions', () => {
      expect(canTransitionOrderStatus('PENDING_SELLER', 'SHIPPED')).toBe(false);
      expect(canTransitionOrderStatus('SHIPPED', 'CANCELLED')).toBe(false);
      expect(canTransitionOrderStatus('REJECTED', 'CONFIRMED')).toBe(false);
      expect(canTransitionOrderStatus('CANCELLED', 'CONFIRMED')).toBe(false);
    });
  });

  describe('Payment State Machine', () => {
    it('never allows skipping verification for manual transfers', () => {
      expect(canTransitionPaymentStatus('PENDING', 'PAID')).toBe(false);
      expect(
        canTransitionPaymentStatus('PENDING', 'AWAITING_VERIFICATION'),
      ).toBe(true);
      expect(
        canTransitionPaymentStatus('AWAITING_VERIFICATION', 'PAID'),
      ).toBe(true);
      expect(
        canTransitionPaymentStatus('AWAITING_VERIFICATION', 'FAILED'),
      ).toBe(true);
    });

    it('allows gateway processing and refund paths', () => {
      expect(canTransitionPaymentStatus('PENDING', 'PROCESSING')).toBe(true);
      expect(canTransitionPaymentStatus('PROCESSING', 'PAID')).toBe(true);
      expect(canTransitionPaymentStatus('PROCESSING', 'EXPIRED')).toBe(true);
      expect(canTransitionPaymentStatus('PAID', 'REFUND_PENDING')).toBe(true);
      expect(canTransitionPaymentStatus('REFUND_PENDING', 'REFUNDED')).toBe(true);
      expect(
        canTransitionPaymentStatus('REFUND_PENDING', 'PARTIALLY_REFUNDED'),
      ).toBe(true);
    });
  });

  describe('Cancellation Rules 2.4 & Request State Machine', () => {
    it('enforces order-state-dependent cancellation eligibility', () => {
      expect(getCancellationEligibility('PENDING_SELLER')).toBe('DIRECT_ALLOWED');
      expect(getCancellationEligibility('CONFIRMED')).toBe('REQUEST_REVIEW');
      expect(getCancellationEligibility('PROCESSING')).toBe('REQUEST_REVIEW');
      expect(getCancellationEligibility('READY_FOR_SHIPMENT')).toBe(
        'EXCEPTIONAL_REVIEW',
      );
      expect(getCancellationEligibility('SHIPPED')).toBe(
        'RETURN_OR_DISPUTE_ONLY',
      );
      expect(getCancellationEligibility('DELIVERED')).toBe(
        'RETURN_OR_DISPUTE_ONLY',
      );
      expect(getCancellationEligibility('REJECTED')).toBe('NOT_ALLOWED');
      expect(getCancellationEligibility('CANCELLED')).toBe('NOT_ALLOWED');
    });

    it('enforces cancellation request state transitions', () => {
      expect(canTransitionCancellationStatus('REQUESTED', 'APPROVED')).toBe(true);
      expect(canTransitionCancellationStatus('REQUESTED', 'REJECTED')).toBe(true);
      expect(canTransitionCancellationStatus('APPROVED', 'EXECUTED')).toBe(true);
      expect(canTransitionCancellationStatus('APPROVED', 'REJECTED')).toBe(true);
      expect(canTransitionCancellationStatus('EXECUTED', 'REJECTED')).toBe(false);
    });
  });
});
