import { BadRequestException } from '@nestjs/common';
import { RealEstateWorkflowType } from '@prisma/client';

export const VIEWING_TRANSITIONS: Readonly<Record<string, readonly string[]>> = {
  PENDING: ['CONFIRMED', 'RESCHEDULE_REQUESTED', 'REJECTED', 'CANCELLED', 'EXPIRED'],
  RESCHEDULE_REQUESTED: ['RESCHEDULED', 'CONFIRMED', 'REJECTED', 'CANCELLED', 'EXPIRED'],
  RESCHEDULED: ['CONFIRMED', 'RESCHEDULE_REQUESTED', 'IN_PROGRESS', 'CANCELLED', 'NO_SHOW', 'EXPIRED'],
  CONFIRMED: ['IN_PROGRESS', 'RESCHEDULE_REQUESTED', 'COMPLETED', 'CANCELLED', 'NO_SHOW', 'EXPIRED'],
  IN_PROGRESS: ['COMPLETED', 'NO_SHOW', 'CANCELLED'],
  COMPLETED: [],
  NO_SHOW: [],
  CANCELLED: [],
  REJECTED: [],
  EXPIRED: [],
};

export const NEGOTIATION_TRANSITIONS: Readonly<Record<string, readonly string[]>> = {
  PENDING: ['COUNTER_OFFERED', 'ACCEPTED', 'REJECTED', 'WITHDRAWN', 'CANCELLED', 'EXPIRED'],
  COUNTER_OFFERED: ['COUNTER_OFFERED', 'ACCEPTED', 'REJECTED', 'WITHDRAWN', 'CANCELLED', 'EXPIRED'],
  ACCEPTED: ['AGREEMENT_REACHED', 'CANCELLED'],
  AGREEMENT_REACHED: [],
  REJECTED: [],
  WITHDRAWN: [],
  CANCELLED: [],
  EXPIRED: [],
};

export const RENTAL_TRANSITIONS: Readonly<Record<string, readonly string[]>> = {
  PENDING: ['UNDER_REVIEW', 'APPROVED', 'REJECTED', 'MODIFICATION_REQUESTED', 'CANCELLED', 'EXPIRED'],
  UNDER_REVIEW: ['APPROVED', 'REJECTED', 'MODIFICATION_REQUESTED', 'CANCELLED', 'EXPIRED'],
  MODIFICATION_REQUESTED: ['PENDING', 'UNDER_REVIEW', 'APPROVED', 'REJECTED', 'CANCELLED', 'EXPIRED'],
  APPROVED: ['AGREEMENT_REACHED', 'CANCELLED'],
  AGREEMENT_REACHED: [],
  REJECTED: [],
  CANCELLED: [],
  EXPIRED: [],
};

export const PROJECT_INQUIRY_TRANSITIONS: Readonly<Record<string, readonly string[]>> = {
  PENDING: ['UNDER_REVIEW', 'INFORMATION_SENT', 'APPROVED', 'REJECTED', 'CANCELLED', 'EXPIRED'],
  UNDER_REVIEW: ['INFORMATION_SENT', 'APPROVED', 'REJECTED', 'CANCELLED', 'EXPIRED'],
  INFORMATION_SENT: ['UNDER_REVIEW', 'APPROVED', 'CANCELLED', 'EXPIRED'],
  APPROVED: [],
  REJECTED: [],
  CANCELLED: [],
  EXPIRED: [],
};

export const UNIT_RESERVATION_TRANSITIONS: Readonly<Record<string, readonly string[]>> = {
  PENDING: ['UNDER_REVIEW', 'UNIT_RESERVED', 'REJECTED', 'CANCELLED', 'EXPIRED'],
  UNDER_REVIEW: ['UNIT_RESERVED', 'REJECTED', 'CANCELLED', 'EXPIRED'],
  UNIT_RESERVED: ['APPROVED', 'CANCELLED', 'EXPIRED'],
  APPROVED: [],
  REJECTED: [],
  CANCELLED: [],
  EXPIRED: [],
};

const TRANSITION_MAP: Record<RealEstateWorkflowType, Readonly<Record<string, readonly string[]>>> = {
  VIEWING: VIEWING_TRANSITIONS,
  NEGOTIATION: NEGOTIATION_TRANSITIONS,
  RENTAL: RENTAL_TRANSITIONS,
  PAYMENT_PLAN_INQUIRY: PROJECT_INQUIRY_TRANSITIONS,
  UNIT_RESERVATION: UNIT_RESERVATION_TRANSITIONS,
};

export const TERMINAL_STATES: ReadonlySet<string> = new Set([
  'COMPLETED',
  'NO_SHOW',
  'CANCELLED',
  'REJECTED',
  'EXPIRED',
  'WITHDRAWN',
  'AGREEMENT_REACHED',
]);

export function canTransition(
  type: RealEstateWorkflowType,
  fromState: string,
  toState: string,
): boolean {
  const table = TRANSITION_MAP[type];
  if (!table) return false;
  const allowed = table[fromState];
  return Array.isArray(allowed) && allowed.includes(toState);
}

export function assertValidTransition(
  type: RealEstateWorkflowType,
  fromState: string,
  toState: string,
): void {
  if (!canTransition(type, fromState, toState)) {
    throw new BadRequestException(
      `Invalid workflow transition for ${type}: ${fromState} -> ${toState}`,
    );
  }
}

export function isTerminalState(state: string): boolean {
  return TERMINAL_STATES.has(state);
}
