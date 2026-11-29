import { BadRequestException } from '@nestjs/common';

export enum MembershipStatus {
  NOT_APPLIED = 'NOT_APPLIED',
  DRAFT = 'DRAFT',
  PENDING = 'PENDING',
  UNDER_REVIEW = 'UNDER_REVIEW',
  NEEDS_MORE_INFORMATION = 'NEEDS_MORE_INFORMATION',
  APPROVED = 'APPROVED',
  REJECTED = 'REJECTED',
  SUSPENDED = 'SUSPENDED',
  EXPIRED = 'EXPIRED',
}

export enum MembershipVerificationLevel {
  BASIC = 'BASIC',
  IDENTITY_VERIFIED = 'IDENTITY_VERIFIED',
  BUSINESS_VERIFIED = 'BUSINESS_VERIFIED',
}

export const ACTIVE_IN_FLIGHT_APPLICATION_STATUSES = new Set<string>([
  MembershipStatus.DRAFT,
  MembershipStatus.PENDING,
  MembershipStatus.UNDER_REVIEW,
  MembershipStatus.NEEDS_MORE_INFORMATION,
]);

const VALID_TRANSITIONS: Record<MembershipStatus, ReadonlySet<MembershipStatus>> =
  {
    [MembershipStatus.NOT_APPLIED]: new Set([MembershipStatus.DRAFT]),
    [MembershipStatus.DRAFT]: new Set([MembershipStatus.PENDING]),
    [MembershipStatus.PENDING]: new Set([
      MembershipStatus.UNDER_REVIEW,
      MembershipStatus.APPROVED,
      MembershipStatus.REJECTED,
      MembershipStatus.NEEDS_MORE_INFORMATION,
    ]),
    [MembershipStatus.UNDER_REVIEW]: new Set([
      MembershipStatus.APPROVED,
      MembershipStatus.REJECTED,
      MembershipStatus.NEEDS_MORE_INFORMATION,
    ]),
    [MembershipStatus.NEEDS_MORE_INFORMATION]: new Set([
      MembershipStatus.PENDING,
      MembershipStatus.REJECTED,
    ]),
    [MembershipStatus.APPROVED]: new Set([
      MembershipStatus.SUSPENDED,
      MembershipStatus.EXPIRED,
    ]),
    [MembershipStatus.REJECTED]: new Set([MembershipStatus.PENDING]),
    [MembershipStatus.SUSPENDED]: new Set([MembershipStatus.APPROVED]),
    [MembershipStatus.EXPIRED]: new Set([MembershipStatus.PENDING]),
  };

export function isValidMembershipTransition(
  from: string,
  to: MembershipStatus,
): boolean {
  const allowed = VALID_TRANSITIONS[from as MembershipStatus];
  if (!allowed) return false;
  return allowed.has(to);
}

export function assertValidMembershipTransition(
  from: string,
  to: MembershipStatus,
): void {
  if (!isValidMembershipTransition(from, to)) {
    throw new BadRequestException({
      code: 'INVALID_MEMBERSHIP_TRANSITION',
      message: `Invalid membership status transition from '${from}' to '${to}'.`,
      from,
      to,
    });
  }
}
