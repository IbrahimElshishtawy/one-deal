import { Injectable } from '@nestjs/common';
import { UleAttributeDataType } from '@prisma/client';

export interface UleAttributeDefinitionLike {
  key: string;
  labelAr: string;
  labelEn: string;
  dataType: UleAttributeDataType;
  unit?: string | null;
  isRequired: boolean;
  validationRulesJson?: unknown;
  visibilityRulesJson?: unknown;
  allowedValuesJson?: unknown;
}

export interface UleValidationError {
  key: string;
  code: string;
  message: string;
}

export interface UleValidationResult {
  valid: boolean;
  errors: UleValidationError[];
  sanitizedValues: Record<string, unknown>;
  visibleKeys: string[];
}

interface VisibilityCondition {
  field: string;
  operator: 'eq' | 'neq' | 'in' | 'notIn' | 'exists' | 'gt' | 'lt';
  value?: unknown;
}

interface VisibilityRule {
  match?: 'all' | 'any';
  conditions?: VisibilityCondition[];
}

@Injectable()
export class UleAttributeValidatorService {
  evaluateVisibility(
    visibilityRulesJson: unknown,
    values: Record<string, unknown>,
  ): boolean {
    if (!visibilityRulesJson || typeof visibilityRulesJson !== 'object') {
      return true;
    }

    const rule = visibilityRulesJson as VisibilityRule;
    if (!Array.isArray(rule.conditions) || rule.conditions.length === 0) {
      return true;
    }

    const matchMode = rule.match === 'any' ? 'any' : 'all';
    const results = rule.conditions.map((cond) =>
      this.evaluateCondition(cond, values),
    );

    return matchMode === 'any'
      ? results.some(Boolean)
      : results.every(Boolean);
  }

  private evaluateCondition(
    cond: VisibilityCondition,
    values: Record<string, unknown>,
  ): boolean {
    const actual = values[cond.field];
    switch (cond.operator) {
      case 'exists':
        return actual !== undefined && actual !== null && actual !== '';
      case 'eq':
        return actual === cond.value;
      case 'neq':
        return actual !== cond.value;
      case 'in':
        return Array.isArray(cond.value) && cond.value.includes(actual);
      case 'notIn':
        return Array.isArray(cond.value) && !cond.value.includes(actual);
      case 'gt':
        return (
          typeof actual === 'number' &&
          typeof cond.value === 'number' &&
          actual > cond.value
        );
      case 'lt':
        return (
          typeof actual === 'number' &&
          typeof cond.value === 'number' &&
          actual < cond.value
        );
      default:
        return true;
    }
  }

  validateAll(
    definitions: UleAttributeDefinitionLike[],
    inputValues: Record<string, unknown>,
  ): UleValidationResult {
    const errors: UleValidationError[] = [];
    const sanitizedValues: Record<string, unknown> = {};
    const visibleKeys: string[] = [];

    for (const def of definitions) {
      const isVisible = this.evaluateVisibility(
        def.visibilityRulesJson,
        inputValues,
      );
      if (!isVisible) {
        continue;
      }
      visibleKeys.push(def.key);

      const raw = inputValues[def.key];
      const isEmpty =
        raw === undefined ||
        raw === null ||
        raw === '' ||
        (Array.isArray(raw) && raw.length === 0);

      if (isEmpty) {
        if (def.isRequired) {
          errors.push({
            key: def.key,
            code: 'REQUIRED',
            message: `Attribute "${def.key}" is required.`,
          });
        }
        continue;
      }

      const fieldErrors = this.validateSingle(def, raw);
      if (fieldErrors.length > 0) {
        errors.push(...fieldErrors);
      } else {
        sanitizedValues[def.key] = raw;
      }
    }

    return {
      valid: errors.length === 0,
      errors,
      sanitizedValues,
      visibleKeys,
    };
  }

  private validateSingle(
    def: UleAttributeDefinitionLike,
    value: unknown,
  ): UleValidationError[] {
    const rules = (
      def.validationRulesJson && typeof def.validationRulesJson === 'object'
        ? def.validationRulesJson
        : {}
    ) as Record<string, unknown>;
    const allowedValues = this.extractAllowedValues(def.allowedValuesJson);

    switch (def.dataType) {
      case UleAttributeDataType.TEXT:
      case UleAttributeDataType.LONG_TEXT:
        return this.validateText(def.key, value, rules);

      case UleAttributeDataType.NUMBER:
        return this.validateNumber(def.key, value, rules, true);

      case UleAttributeDataType.DECIMAL:
        return this.validateNumber(def.key, value, rules, false);

      case UleAttributeDataType.BOOLEAN:
        if (typeof value !== 'boolean') {
          return [
            {
              key: def.key,
              code: 'INVALID_BOOLEAN',
              message: `Attribute "${def.key}" must be a boolean.`,
            },
          ];
        }
        return [];

      case UleAttributeDataType.SINGLE_SELECT:
        if (typeof value !== 'string') {
          return [
            {
              key: def.key,
              code: 'INVALID_SELECT',
              message: `Attribute "${def.key}" must be a string option.`,
            },
          ];
        }
        if (allowedValues.length > 0 && !allowedValues.includes(value)) {
          return [
            {
              key: def.key,
              code: 'INVALID_OPTION',
              message: `Value "${value}" is not allowed for "${def.key}".`,
            },
          ];
        }
        return [];

      case UleAttributeDataType.MULTI_SELECT:
        if (
          !Array.isArray(value) ||
          !value.every((v) => typeof v === 'string')
        ) {
          return [
            {
              key: def.key,
              code: 'INVALID_MULTI_SELECT',
              message: `Attribute "${def.key}" must be an array of strings.`,
            },
          ];
        }
        if (
          allowedValues.length > 0 &&
          value.some((v) => !allowedValues.includes(v))
        ) {
          return [
            {
              key: def.key,
              code: 'INVALID_OPTION',
              message: `One or more values are not allowed for "${def.key}".`,
            },
          ];
        }
        return [];

      case UleAttributeDataType.DATE:
        return this.validateDate(def.key, value);

      case UleAttributeDataType.DATE_RANGE:
        return this.validateDateRange(def.key, value);

      case UleAttributeDataType.MEASUREMENT:
        return this.validateMeasurement(def.key, value, rules);

      case UleAttributeDataType.DIMENSIONS:
        return this.validateDimensions(def.key, value, rules);

      case UleAttributeDataType.LOCATION:
        return this.validateLocation(def.key, value);

      case UleAttributeDataType.FILE:
      case UleAttributeDataType.IMAGE:
        return this.validateMediaRef(def.key, value, def.dataType);

      case UleAttributeDataType.URL:
        return this.validateUrl(def.key, value);

      default:
        return [];
    }
  }

  private extractAllowedValues(raw: unknown): string[] {
    if (!Array.isArray(raw)) return [];
    return raw
      .map((item) => {
        if (typeof item === 'string') return item;
        if (item && typeof item === 'object' && 'value' in item) {
          return String((item as { value: unknown }).value);
        }
        return null;
      })
      .filter((v): v is string => v !== null);
  }

  private validateText(
    key: string,
    value: unknown,
    rules: Record<string, unknown>,
  ): UleValidationError[] {
    if (typeof value !== 'string') {
      return [
        {
          key,
          code: 'INVALID_TEXT',
          message: `Attribute "${key}" must be a string.`,
        },
      ];
    }
    const errs: UleValidationError[] = [];
    if (typeof rules.minLength === 'number' && value.length < rules.minLength) {
      errs.push({
        key,
        code: 'MIN_LENGTH',
        message: `Attribute "${key}" must be at least ${rules.minLength} characters.`,
      });
    }
    if (typeof rules.maxLength === 'number' && value.length > rules.maxLength) {
      errs.push({
        key,
        code: 'MAX_LENGTH',
        message: `Attribute "${key}" must be at most ${rules.maxLength} characters.`,
      });
    }
    if (typeof rules.pattern === 'string') {
      const regex = new RegExp(rules.pattern);
      if (!regex.test(value)) {
        errs.push({
          key,
          code: 'PATTERN_MISMATCH',
          message: `Attribute "${key}" does not match required pattern.`,
        });
      }
    }
    return errs;
  }

  private validateNumber(
    key: string,
    value: unknown,
    rules: Record<string, unknown>,
    integerOnly: boolean,
  ): UleValidationError[] {
    if (typeof value !== 'number' || Number.isNaN(value)) {
      return [
        {
          key,
          code: 'INVALID_NUMBER',
          message: `Attribute "${key}" must be a valid number.`,
        },
      ];
    }
    if (integerOnly && !Number.isInteger(value)) {
      return [
        {
          key,
          code: 'INVALID_INTEGER',
          message: `Attribute "${key}" must be an integer.`,
        },
      ];
    }
    const errs: UleValidationError[] = [];
    if (typeof rules.min === 'number' && value < rules.min) {
      errs.push({
        key,
        code: 'MIN_VALUE',
        message: `Attribute "${key}" must be >= ${rules.min}.`,
      });
    }
    if (typeof rules.max === 'number' && value > rules.max) {
      errs.push({
        key,
        code: 'MAX_VALUE',
        message: `Attribute "${key}" must be <= ${rules.max}.`,
      });
    }
    return errs;
  }

  private validateDate(key: string, value: unknown): UleValidationError[] {
    if (typeof value !== 'string' || Number.isNaN(Date.parse(value))) {
      return [
        {
          key,
          code: 'INVALID_DATE',
          message: `Attribute "${key}" must be a valid ISO date string.`,
        },
      ];
    }
    return [];
  }

  private validateDateRange(key: string, value: unknown): UleValidationError[] {
    if (!value || typeof value !== 'object') {
      return [
        {
          key,
          code: 'INVALID_DATE_RANGE',
          message: `Attribute "${key}" must be an object with start and end dates.`,
        },
      ];
    }
    const { start, end } = value as { start?: unknown; end?: unknown };
    if (
      typeof start !== 'string' ||
      typeof end !== 'string' ||
      Number.isNaN(Date.parse(start)) ||
      Number.isNaN(Date.parse(end))
    ) {
      return [
        {
          key,
          code: 'INVALID_DATE_RANGE',
          message: `Attribute "${key}" requires valid ISO start and end dates.`,
        },
      ];
    }
    if (Date.parse(start) > Date.parse(end)) {
      return [
        {
          key,
          code: 'INVALID_DATE_RANGE_ORDER',
          message: `Attribute "${key}" start date must be before or equal to end date.`,
        },
      ];
    }
    return [];
  }

  private validateMeasurement(
    key: string,
    value: unknown,
    rules: Record<string, unknown>,
  ): UleValidationError[] {
    if (!value || typeof value !== 'object') {
      return [
        {
          key,
          code: 'INVALID_MEASUREMENT',
          message: `Attribute "${key}" must be { value: number, unit: string }.`,
        },
      ];
    }
    const { value: amount, unit } = value as {
      value?: unknown;
      unit?: unknown;
    };
    if (
      typeof amount !== 'number' ||
      Number.isNaN(amount) ||
      typeof unit !== 'string' ||
      !unit.trim()
    ) {
      return [
        {
          key,
          code: 'INVALID_MEASUREMENT',
          message: `Attribute "${key}" requires numeric value and non-empty unit.`,
        },
      ];
    }
    const errs = this.validateNumber(key, amount, rules, false);
    if (
      Array.isArray(rules.allowedUnits) &&
      !rules.allowedUnits.includes(unit)
    ) {
      errs.push({
        key,
        code: 'INVALID_UNIT',
        message: `Unit "${unit}" is not allowed for "${key}".`,
      });
    }
    return errs;
  }

  private validateDimensions(
    key: string,
    value: unknown,
    rules: Record<string, unknown>,
  ): UleValidationError[] {
    if (!value || typeof value !== 'object') {
      return [
        {
          key,
          code: 'INVALID_DIMENSIONS',
          message: `Attribute "${key}" must be { width, height, depth?, unit }.`,
        },
      ];
    }
    const { width, height, depth, unit } = value as {
      width?: unknown;
      height?: unknown;
      depth?: unknown;
      unit?: unknown;
    };
    const validPositive = (n: unknown) =>
      typeof n === 'number' && !Number.isNaN(n) && n > 0;
    if (
      !validPositive(width) ||
      !validPositive(height) ||
      (depth !== undefined && !validPositive(depth)) ||
      typeof unit !== 'string' ||
      !unit.trim()
    ) {
      return [
        {
          key,
          code: 'INVALID_DIMENSIONS',
          message: `Attribute "${key}" requires positive width/height (and optional depth) with unit.`,
        },
      ];
    }
    if (
      Array.isArray(rules.allowedUnits) &&
      !rules.allowedUnits.includes(unit)
    ) {
      return [
        {
          key,
          code: 'INVALID_UNIT',
          message: `Unit "${unit}" is not allowed for "${key}".`,
        },
      ];
    }
    return [];
  }

  private validateLocation(key: string, value: unknown): UleValidationError[] {
    if (!value || typeof value !== 'object') {
      return [
        {
          key,
          code: 'INVALID_LOCATION',
          message: `Attribute "${key}" must be { lat, lng, address? }.`,
        },
      ];
    }
    const { lat, lng } = value as { lat?: unknown; lng?: unknown };
    if (
      typeof lat !== 'number' ||
      typeof lng !== 'number' ||
      lat < -90 ||
      lat > 90 ||
      lng < -180 ||
      lng > 180
    ) {
      return [
        {
          key,
          code: 'INVALID_LOCATION',
          message: `Attribute "${key}" requires valid latitude (-90..90) and longitude (-180..180).`,
        },
      ];
    }
    return [];
  }

  private validateMediaRef(
    key: string,
    value: unknown,
    type: UleAttributeDataType,
  ): UleValidationError[] {
    const urlStr =
      typeof value === 'string'
        ? value
        : value && typeof value === 'object' && 'url' in value
          ? (value as { url?: unknown }).url
          : null;

    if (typeof urlStr !== 'string' || !this.isValidHttpUrl(urlStr)) {
      return [
        {
          key,
          code: type === UleAttributeDataType.IMAGE ? 'INVALID_IMAGE' : 'INVALID_FILE',
          message: `Attribute "${key}" must provide a valid HTTP(S) URL.`,
        },
      ];
    }
    return [];
  }

  private validateUrl(key: string, value: unknown): UleValidationError[] {
    if (typeof value !== 'string' || !this.isValidHttpUrl(value)) {
      return [
        {
          key,
          code: 'INVALID_URL',
          message: `Attribute "${key}" must be a valid HTTP(S) URL.`,
        },
      ];
    }
    return [];
  }

  private isValidHttpUrl(str: string): boolean {
    try {
      const parsed = new URL(str);
      return parsed.protocol === 'http:' || parsed.protocol === 'https:';
    } catch {
      return false;
    }
  }
}
