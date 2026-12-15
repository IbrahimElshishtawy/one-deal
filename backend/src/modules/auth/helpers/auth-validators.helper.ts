import { BadRequestException } from '@nestjs/common';
import {
  CURRENT_PRIVACY_VERSION,
  CURRENT_TERMS_VERSION,
} from '../../support/legal-documents.data';

const FULL_NAME_MIN = 2;
const FULL_NAME_MAX = 80;
const EMAIL_MAX = 254;

// Supports Arabic, Latin, and Unicode letters; rejects numeric-only or symbol-only strings.
const HAS_LETTER_REGEX = /[\p{L}]/u;
const EMAIL_REGEX = /^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$/;

export function normalizeFullName(raw: string): string {
  return raw.trim().replace(/\s+/g, ' ');
}

export function validateAndNormalizeFullName(raw?: string | null): string {
  const normalized = normalizeFullName(raw ?? '');
  if (!normalized) {
    throw new BadRequestException({
      error: 'INVALID_FULL_NAME',
      message: 'Full name is required.',
      messageAr: 'من فضلك أدخل الاسم الكامل.',
    });
  }
  if (normalized.length < FULL_NAME_MIN || normalized.length > FULL_NAME_MAX) {
    throw new BadRequestException({
      error: 'INVALID_FULL_NAME',
      message: `Full name must be between ${FULL_NAME_MIN} and ${FULL_NAME_MAX} characters.`,
      messageAr: `يجب أن يتراوح الاسم الكامل بين ${FULL_NAME_MIN} و${FULL_NAME_MAX} حرفاً.`,
    });
  }
  if (!HAS_LETTER_REGEX.test(normalized)) {
    throw new BadRequestException({
      error: 'INVALID_FULL_NAME',
      message: 'Full name must contain valid letters.',
      messageAr: 'يرجى إدخال اسم صحيح يحتوي على حروف.',
    });
  }
  return normalized;
}

export function normalizeEmailAddress(raw: string): string {
  return raw.trim().toLowerCase();
}

export function validateAndNormalizeEmail(raw?: string | null): string {
  const normalized = normalizeEmailAddress(raw ?? '');
  if (
    !normalized ||
    normalized.length > EMAIL_MAX ||
    !EMAIL_REGEX.test(normalized)
  ) {
    throw new BadRequestException({
      error: 'INVALID_EMAIL',
      message: 'Invalid email address format.',
      messageAr: 'البريد الإلكتروني غير صالح.',
    });
  }
  return normalized;
}

export interface LegalConsentInput {
  acceptedTerms?: boolean;
  acceptedPrivacy?: boolean;
  termsVersion?: string;
  privacyVersion?: string;
}

export function validateLegalConsent(input: LegalConsentInput): {
  termsVersion: string;
  privacyVersion: string;
} {
  if (input.acceptedTerms !== true || input.acceptedPrivacy !== true) {
    throw new BadRequestException({
      error: 'LEGAL_CONSENT_REQUIRED',
      message:
        'You must accept the Terms & Conditions and Privacy Policy to register.',
      messageAr: 'يجب الموافقة على الشروط والأحكام وسياسة الخصوصية لإتمام التسجيل.',
    });
  }

  const termsVersion = (input.termsVersion ?? CURRENT_TERMS_VERSION).trim();
  const privacyVersion = (input.privacyVersion ?? CURRENT_PRIVACY_VERSION).trim();

  if (
    termsVersion !== CURRENT_TERMS_VERSION ||
    privacyVersion !== CURRENT_PRIVACY_VERSION
  ) {
    throw new BadRequestException({
      error: 'LEGAL_VERSION_OUTDATED',
      message:
        'Please review and accept the latest version of the Terms & Conditions and Privacy Policy.',
      messageAr:
        'يرجى مراجعة والموافقة على أحدث إصدار من الشروط والأحكام وسياسة الخصوصية.',
      requiredTermsVersion: CURRENT_TERMS_VERSION,
      requiredPrivacyVersion: CURRENT_PRIVACY_VERSION,
    });
  }

  return { termsVersion, privacyVersion };
}
