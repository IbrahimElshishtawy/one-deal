import { BadRequestException } from '@nestjs/common';
import {
  normalizeEmailAddress,
  normalizeFullName,
  validateAndNormalizeEmail,
  validateAndNormalizeFullName,
  validateLegalConsent,
} from './auth-validators.helper';
import {
  CURRENT_PRIVACY_VERSION,
  CURRENT_TERMS_VERSION,
} from '../../support/legal-documents.data';

describe('auth-validators.helper', () => {
  describe('validateAndNormalizeFullName', () => {
    it('rejects empty and whitespace-only names', () => {
      expect(() => validateAndNormalizeFullName('')).toThrow(BadRequestException);
      expect(() => validateAndNormalizeFullName('    ')).toThrow(BadRequestException);
    });

    it('rejects numeric-only and symbol-only names', () => {
      expect(() => validateAndNormalizeFullName('123456')).toThrow(BadRequestException);
      expect(() => validateAndNormalizeFullName('!@#$%^&*')).toThrow(BadRequestException);
    });

    it('accepts Arabic, English, and multi-part names and normalizes whitespace', () => {
      expect(validateAndNormalizeFullName('  أحمد   محمد   علي  ')).toBe('أحمد محمد علي');
      expect(validateAndNormalizeFullName('  Ibrahim   El-Shishtawy ')).toBe('Ibrahim El-Shishtawy');
      expect(normalizeFullName('  Sara   Hassan  ')).toBe('Sara Hassan');
    });
  });

  describe('validateAndNormalizeEmail', () => {
    it('normalizes valid email addresses to lowercase', () => {
      expect(validateAndNormalizeEmail('  User.Name@Example.COM  ')).toBe('user.name@example.com');
      expect(normalizeEmailAddress(' Test@DealOne.App ')).toBe('test@dealone.app');
    });

    it('rejects invalid email formats', () => {
      expect(() => validateAndNormalizeEmail('not-an-email')).toThrow(BadRequestException);
      expect(() => validateAndNormalizeEmail('user@')).toThrow(BadRequestException);
      expect(() => validateAndNormalizeEmail('@domain.com')).toThrow(BadRequestException);
    });
  });

  describe('validateLegalConsent', () => {
    it('rejects missing terms or privacy acceptance', () => {
      expect(() =>
        validateLegalConsent({ acceptedTerms: false, acceptedPrivacy: true }),
      ).toThrow(BadRequestException);
      expect(() =>
        validateLegalConsent({ acceptedTerms: true, acceptedPrivacy: false }),
      ).toThrow(BadRequestException);
    });

    it('rejects outdated legal document versions', () => {
      expect(() =>
        validateLegalConsent({
          acceptedTerms: true,
          acceptedPrivacy: true,
          termsVersion: 'v0.1',
          privacyVersion: CURRENT_PRIVACY_VERSION,
        }),
      ).toThrow(BadRequestException);
    });

    it('accepts valid consent with current document versions', () => {
      expect(
        validateLegalConsent({
          acceptedTerms: true,
          acceptedPrivacy: true,
          termsVersion: CURRENT_TERMS_VERSION,
          privacyVersion: CURRENT_PRIVACY_VERSION,
        }),
      ).toEqual({
        termsVersion: CURRENT_TERMS_VERSION,
        privacyVersion: CURRENT_PRIVACY_VERSION,
      });
    });
  });
});
