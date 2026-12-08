import {
  ModerationStatus,
  PublicationStatus,
  AvailabilityStatus,
} from '../../core/enums/domain.enums';
import { BadRequestException, ForbiddenException } from '@nestjs/common';

/**
 * Deal One — Orthogonal 3-Axis Listing Lifecycle State Machine
 *
 * Implements Pattern C from `27_BACKEND_DESIGN_PATTERNS.md` and ADR-007.
 * Decouples the listing lifecycle into three strictly orthogonal, independent dimensions:
 *
 * 1. Moderation Axis: draft -> pending -> approved | rejected
 * 2. Publication Axis: unpublished -> published -> hidden | archived | expired
 * 3. Availability Axis: available -> reserved | sold | rented | out_of_stock | discontinued
 *
 * Rule: Only a listing with (approved × published × available) is publicly discoverable in buyer feed.
 */

export type ListingLifecycleAxis =
  'moderation' | 'publication' | 'availability';

export const VALID_MODERATION_TRANSITIONS: Record<
  ModerationStatus,
  readonly ModerationStatus[]
> = {
  [ModerationStatus.DRAFT]: [ModerationStatus.PENDING],
  [ModerationStatus.PENDING]: [
    ModerationStatus.APPROVED,
    ModerationStatus.REJECTED,
    ModerationStatus.CHANGES_REQUIRED,
  ],
  [ModerationStatus.CHANGES_REQUIRED]: [ModerationStatus.PENDING],
  [ModerationStatus.APPROVED]: [
    ModerationStatus.PENDING,
    ModerationStatus.REJECTED,
    ModerationStatus.CHANGES_REQUIRED,
  ],
  [ModerationStatus.REJECTED]: [ModerationStatus.PENDING],
};

export const VALID_PUBLICATION_TRANSITIONS: Record<
  PublicationStatus,
  readonly PublicationStatus[]
> = {
  [PublicationStatus.UNPUBLISHED]: [
    PublicationStatus.PUBLISHED,
    PublicationStatus.ARCHIVED,
  ],
  [PublicationStatus.PUBLISHED]: [
    PublicationStatus.HIDDEN,
    PublicationStatus.EXPIRED,
    PublicationStatus.ARCHIVED,
  ],
  [PublicationStatus.HIDDEN]: [
    PublicationStatus.PUBLISHED,
    PublicationStatus.ARCHIVED,
  ],
  [PublicationStatus.EXPIRED]: [
    PublicationStatus.PUBLISHED,
    PublicationStatus.ARCHIVED,
  ],
  [PublicationStatus.ARCHIVED]: [], // Terminal state
};

export const VALID_AVAILABILITY_TRANSITIONS: Record<
  AvailabilityStatus,
  readonly AvailabilityStatus[]
> = {
  [AvailabilityStatus.AVAILABLE]: [
    AvailabilityStatus.RESERVED,
    AvailabilityStatus.SOLD,
    AvailabilityStatus.RENTED,
    AvailabilityStatus.OUT_OF_STOCK,
    AvailabilityStatus.DISCONTINUED,
  ],
  [AvailabilityStatus.RESERVED]: [
    AvailabilityStatus.AVAILABLE,
    AvailabilityStatus.SOLD,
    AvailabilityStatus.RENTED,
  ],
  [AvailabilityStatus.SOLD]: [
    AvailabilityStatus.AVAILABLE,
    AvailabilityStatus.DISCONTINUED,
  ],
  [AvailabilityStatus.RENTED]: [
    AvailabilityStatus.AVAILABLE,
    AvailabilityStatus.DISCONTINUED,
  ],
  [AvailabilityStatus.OUT_OF_STOCK]: [
    AvailabilityStatus.AVAILABLE,
    AvailabilityStatus.DISCONTINUED,
  ],
  [AvailabilityStatus.DISCONTINUED]: [AvailabilityStatus.AVAILABLE],
};

export function assertValidModerationTransition(
  current: ModerationStatus,
  target: ModerationStatus,
): void {
  const allowed = VALID_MODERATION_TRANSITIONS[current];
  if (!allowed || !allowed.includes(target)) {
    throw new BadRequestException(
      `Invalid moderation transition from '${current}' to '${target}'. Allowed targets: [${(allowed || []).join(', ')}]`,
    );
  }
}

export function assertValidPublicationTransition(
  current: PublicationStatus,
  target: PublicationStatus,
): void {
  const allowed = VALID_PUBLICATION_TRANSITIONS[current];
  if (!allowed || !allowed.includes(target)) {
    throw new BadRequestException(
      `Invalid publication transition from '${current}' to '${target}'. Allowed targets: [${(allowed || []).join(', ')}]`,
    );
  }
}

export function assertValidAvailabilityTransition(
  current: AvailabilityStatus,
  target: AvailabilityStatus,
): void {
  const allowed = VALID_AVAILABILITY_TRANSITIONS[current];
  if (!allowed || !allowed.includes(target)) {
    throw new BadRequestException(
      `Invalid availability transition from '${current}' to '${target}'. Allowed targets: [${(allowed || []).join(', ')}]`,
    );
  }
}

export function assertValidTransition(
  axis: 'moderation',
  current: ModerationStatus,
  target: ModerationStatus,
): void;
export function assertValidTransition(
  axis: 'publication',
  current: PublicationStatus,
  target: PublicationStatus,
): void;
export function assertValidTransition(
  axis: 'availability',
  current: AvailabilityStatus,
  target: AvailabilityStatus,
): void;
export function assertValidTransition(
  axis: ListingLifecycleAxis,
  current: string,
  target: string,
): void;
export function assertValidTransition(
  axis: ListingLifecycleAxis,
  current: string,
  target: string,
): void {
  switch (axis) {
    case 'moderation':
      return assertValidModerationTransition(
        current as ModerationStatus,
        target as ModerationStatus,
      );
    case 'publication':
      return assertValidPublicationTransition(
        current as PublicationStatus,
        target as PublicationStatus,
      );
    case 'availability':
      return assertValidAvailabilityTransition(
        current as AvailabilityStatus,
        target as AvailabilityStatus,
      );
    default:
      throw new BadRequestException(`Unknown lifecycle axis: '${axis}'`);
  }
}

/**
 * Checks whether a listing is eligible for public buyer search and feed indexation.
 * Strictly enforces that all 3 dimensions must be:
 * (moderation = approved) AND (publication = published) AND (availability = available).
 */
export function isListingPubliclyVisible(listing: {
  moderationStatus: string;
  publicationStatus: string;
  availabilityStatus: string;
}): boolean {
  return (
    listing.moderationStatus === ModerationStatus.APPROVED &&
    listing.publicationStatus === PublicationStatus.PUBLISHED &&
    listing.availabilityStatus === AvailabilityStatus.AVAILABLE
  );
}

/**
 * Validates whether a listing can be published based on its moderation,
 * admin suspension, and availability status.
 */
export function assertCanPublish(listing: {
  moderationStatus: string;
  availabilityStatus: string;
  isAdminSuspended?: boolean;
}): boolean {
  if (listing.isAdminSuspended) {
    throw new ForbiddenException(
      'Cannot publish listing: this listing was suspended by an administrator and requires admin restoration.',
    );
  }
  if (listing.moderationStatus !== ModerationStatus.APPROVED) {
    throw new BadRequestException(
      `Cannot publish listing with moderationStatus '${listing.moderationStatus}'. Moderation status must be '${ModerationStatus.APPROVED}'.`,
    );
  }
  if (
    listing.availabilityStatus === AvailabilityStatus.SOLD ||
    listing.availabilityStatus === AvailabilityStatus.DISCONTINUED
  ) {
    throw new BadRequestException(
      `Cannot publish listing with availabilityStatus '${listing.availabilityStatus}'. Item is not available.`,
    );
  }
  return true;
}

export type SellerListingAction =
  | 'view_details'
  | 'edit'
  | 'preview_public'
  | 'submit_for_review'
  | 'pause'
  | 'activate'
  | 'mark_sold'
  | 'mark_rented'
  | 'mark_available'
  | 'renew'
  | 'duplicate'
  | 'archive'
  | 'delete'
  | 'view_analytics'
  | 'view_rejection_reason';

/**
 * Centralized seller-allowed actions computation based on the 3-axis lifecycle
 * and admin suspension guard. Ensures sellers never see or trigger actions
 * forbidden by business rules or admin decisions.
 */
export function computeSellerAllowedActions(listing: {
  moderationStatus: string;
  publicationStatus: string;
  availabilityStatus: string;
  listingKind?: string;
  isAdminSuspended?: boolean;
}): SellerListingAction[] {
  const mod = (listing.moderationStatus || '').toLowerCase();
  const pub = (listing.publicationStatus || '').toLowerCase();
  const avail = (listing.availabilityStatus || '').toLowerCase();
  const kind = (listing.listingKind || 'sale').toLowerCase();
  const isSuspended = Boolean(listing.isAdminSuspended);

  const actions: SellerListingAction[] = ['view_details', 'view_analytics'];

  if (pub === PublicationStatus.ARCHIVED) {
    actions.push('duplicate');
    return actions;
  }

  const isPublished =
    mod === ModerationStatus.APPROVED &&
    pub === PublicationStatus.PUBLISHED &&
    !isSuspended;
  const isPaused =
    mod === ModerationStatus.APPROVED &&
    pub === PublicationStatus.HIDDEN &&
    !isSuspended;
  const isExpired =
    mod === ModerationStatus.APPROVED &&
    pub === PublicationStatus.EXPIRED &&
    !isSuspended;
  const isSoldOrRented =
    avail === AvailabilityStatus.SOLD || avail === AvailabilityStatus.RENTED;

  if (isPublished && avail === AvailabilityStatus.AVAILABLE) {
    actions.push('preview_public');
  }

  if (!isSuspended) {
    actions.push('edit');
  }

  if (
    !isSuspended &&
    (mod === ModerationStatus.DRAFT ||
      mod === ModerationStatus.REJECTED ||
      mod === ModerationStatus.CHANGES_REQUIRED)
  ) {
    actions.push('submit_for_review');
  }

  if (
    mod === ModerationStatus.REJECTED ||
    mod === ModerationStatus.CHANGES_REQUIRED ||
    isSuspended
  ) {
    actions.push('view_rejection_reason');
  }

  if (isPublished) {
    actions.push('pause');
  }

  if (isPaused && !isSoldOrRented) {
    actions.push('activate');
  }

  if (isPublished && !isSoldOrRented) {
    if (kind === 'rent') {
      actions.push('mark_rented');
    } else {
      actions.push('mark_sold');
    }
  }

  if (isSoldOrRented && !isSuspended) {
    actions.push('mark_available');
  }

  if ((isExpired || isPublished) && !isSoldOrRented) {
    actions.push('renew');
  }

  actions.push('duplicate');
  actions.push('archive');
  actions.push('delete');

  return actions;
}

/**
 * Computes a 0-100 data completeness score for seller listing cards.
 */
export function computeListingCompleteness(listing: {
  title?: string | null;
  description?: string | null;
  price?: number | string | { toNumber?: () => number } | null;
  mediaCount?: number;
  cityName?: string | null;
  areaId?: string | null;
  attributes?: unknown;
}): number {
  let score = 0;
  if (listing.title && listing.title.trim().length >= 10) score += 20;
  if (listing.description && listing.description.trim().length >= 20) score += 20;
  const numericPrice =
    typeof listing.price === 'number'
      ? listing.price
      : typeof listing.price === 'string'
        ? Number(listing.price)
        : listing.price && typeof listing.price.toNumber === 'function'
          ? listing.price.toNumber()
          : 0;
  if (numericPrice > 0) score += 15;
  if ((listing.mediaCount ?? 0) >= 1) score += 20;
  if ((listing.mediaCount ?? 0) >= 3) score += 10;
  if (listing.cityName || listing.areaId) score += 10;
  if (
    listing.attributes &&
    typeof listing.attributes === 'object' &&
    Object.keys(listing.attributes as Record<string, unknown>).length > 0
  ) {
    score += 5;
  }
  return Math.min(100, score);
}

/**
 * @deprecated Legacy 1D transition helper kept for temporary compatibility.
 * Delegates to assertValidPublicationTransition.
 */
export function assertValidListingTransition(
  currentStatus: PublicationStatus,
  targetStatus: PublicationStatus,
): void {
  assertValidPublicationTransition(currentStatus, targetStatus);
}
