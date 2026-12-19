import { BadRequestException } from '@nestjs/common';
import { RealEstateWorkflowType } from '@prisma/client';
import {
  assertValidTransition,
  canTransition,
  isTerminalState,
} from './real-estate-workflow.state-machine';

describe('RealEstateWorkflowStateMachine', () => {
  it('allows valid VIEWING lifecycle transitions', () => {
    expect(canTransition(RealEstateWorkflowType.VIEWING, 'PENDING', 'CONFIRMED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.VIEWING, 'PENDING', 'RESCHEDULE_REQUESTED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.VIEWING, 'RESCHEDULE_REQUESTED', 'RESCHEDULED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.VIEWING, 'CONFIRMED', 'COMPLETED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.VIEWING, 'CONFIRMED', 'NO_SHOW')).toBe(true);
  });

  it('rejects invalid transitions from terminal states', () => {
    expect(isTerminalState('COMPLETED')).toBe(true);
    expect(isTerminalState('AGREEMENT_REACHED')).toBe(true);
    expect(() =>
      assertValidTransition(RealEstateWorkflowType.VIEWING, 'COMPLETED', 'PENDING'),
    ).toThrow(BadRequestException);
    expect(() =>
      assertValidTransition(RealEstateWorkflowType.NEGOTIATION, 'AGREEMENT_REACHED', 'COUNTER_OFFERED'),
    ).toThrow(BadRequestException);
  });

  it('allows full NEGOTIATION offer/counter-offer/agreement flow', () => {
    expect(canTransition(RealEstateWorkflowType.NEGOTIATION, 'PENDING', 'COUNTER_OFFERED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.NEGOTIATION, 'COUNTER_OFFERED', 'COUNTER_OFFERED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.NEGOTIATION, 'COUNTER_OFFERED', 'ACCEPTED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.NEGOTIATION, 'ACCEPTED', 'AGREEMENT_REACHED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.NEGOTIATION, 'PENDING', 'WITHDRAWN')).toBe(true);
  });

  it('allows full RENTAL request flow', () => {
    expect(canTransition(RealEstateWorkflowType.RENTAL, 'PENDING', 'UNDER_REVIEW')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.RENTAL, 'UNDER_REVIEW', 'MODIFICATION_REQUESTED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.RENTAL, 'MODIFICATION_REQUESTED', 'PENDING')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.RENTAL, 'UNDER_REVIEW', 'APPROVED')).toBe(true);
    expect(canTransition(RealEstateWorkflowType.RENTAL, 'APPROVED', 'AGREEMENT_REACHED')).toBe(true);
  });

  it('separates PAYMENT_PLAN_INQUIRY from UNIT_RESERVATION transitions', () => {
    expect(
      canTransition(RealEstateWorkflowType.PAYMENT_PLAN_INQUIRY, 'PENDING', 'INFORMATION_SENT'),
    ).toBe(true);
    expect(
      canTransition(RealEstateWorkflowType.PAYMENT_PLAN_INQUIRY, 'PENDING', 'UNIT_RESERVED'),
    ).toBe(false);
    expect(
      canTransition(RealEstateWorkflowType.UNIT_RESERVATION, 'PENDING', 'UNIT_RESERVATION'),
    ).toBe(false);
    expect(
      canTransition(RealEstateWorkflowType.UNIT_RESERVATION, 'PENDING', 'UNIT_RESERVED'),
    ).toBe(true);
    expect(
      canTransition(RealEstateWorkflowType.UNIT_RESERVATION, 'UNIT_RESERVED', 'APPROVED'),
    ).toBe(true);
  });
});
