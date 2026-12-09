import { BadRequestException, Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import {
  FILTER_SECURITY_LIMITS,
  FilterClause,
  FilterGroupClause,
  FilterOperator,
  SUPPORTED_FILTER_OPERATORS,
} from './filters.types';

export interface AllowedDefinitionMeta {
  key: string;
  dataType: string;
  allowedOperators: string[];
  defaultOperator: string;
  uiConfig?: Record<string, unknown>;
}

@Injectable()
export class FilterQueryBuilderService {
  private readonly operatorSet = new Set<string>(SUPPORTED_FILTER_OPERATORS);

  /**
   * Parses and validates a client-supplied `filters` payload.
   * Supports:
   * - Flat map: `{ rooms: { operator: 'between', min: 2, max: 4 }, furnished: true }`
   * - Clause array: `[{ key: 'rooms', operator: 'gte', value: 3 }]`
   * - Nested AND/OR group: `{ logic: 'AND', clauses: [...] }`
   *
   * Strictly enforces:
   * - Allowed keys per category (no arbitrary column injection)
   * - Allowed operators per attribute definition
   * - Complexity bounds (max clauses, max nesting depth, max IN array length)
   * - 100% parameterized Prisma `where` output (zero raw SQL)
   */
  buildAttributeWhere(
    rawFilters: unknown,
    allowedDefs: Map<string, AllowedDefinitionMeta>,
    options?: { allowUnregisteredLegacyKeys?: boolean },
  ): {
    prismaWhere: Prisma.ListingWhereInput | null;
    appliedClauses: FilterClause[];
  } {
    if (rawFilters === undefined || rawFilters === null || rawFilters === '') {
      return { prismaWhere: null, appliedClauses: [] };
    }

    let parsed: unknown = rawFilters;
    if (typeof rawFilters === 'string') {
      try {
        parsed = JSON.parse(rawFilters);
      } catch {
        throw new BadRequestException('Invalid JSON format for filters parameter');
      }
    }

    const appliedClauses: FilterClause[] = [];
    const state = { clauseCount: 0 };

    const normalizedGroup = this.normalizeToGroup(parsed);
    if (!normalizedGroup || normalizedGroup.clauses.length === 0) {
      return { prismaWhere: null, appliedClauses: [] };
    }

    const prismaWhere = this.compileGroup(
      normalizedGroup,
      allowedDefs,
      0,
      state,
      appliedClauses,
      options?.allowUnregisteredLegacyKeys ?? false,
    );

    return { prismaWhere, appliedClauses };
  }

  private normalizeToGroup(input: unknown): FilterGroupClause | null {
    if (Array.isArray(input)) {
      return {
        logic: 'AND',
        clauses: input as Array<FilterClause | FilterGroupClause>,
      };
    }

    if (input && typeof input === 'object') {
      const obj = input as Record<string, unknown>;
      if (
        (obj.logic === 'AND' || obj.logic === 'OR') &&
        Array.isArray(obj.clauses)
      ) {
        return {
          logic: obj.logic,
          clauses: obj.clauses as Array<FilterClause | FilterGroupClause>,
        };
      }

      // Flat key->value or key->{operator, value, min, max} map
      const clauses: FilterClause[] = [];
      for (const [key, rawVal] of Object.entries(obj)) {
        if (rawVal === undefined || rawVal === null || rawVal === '') continue;

        if (
          rawVal &&
          typeof rawVal === 'object' &&
          !Array.isArray(rawVal)
        ) {
          const spec = rawVal as Record<string, unknown>;
          const hasMin = spec.min !== undefined && spec.min !== null && spec.min !== '';
          const hasMax = spec.max !== undefined && spec.max !== null && spec.max !== '';
          let op = spec.operator as FilterOperator | undefined;
          if (!op) {
            if (hasMin && hasMax) op = 'between';
            else if (hasMin) op = 'gte';
            else if (hasMax) op = 'lte';
            else op = 'eq';
          }
          clauses.push({
            key,
            operator: op,
            value: spec.value,
            min: spec.min as number | string | undefined,
            max: spec.max as number | string | undefined,
          });
        } else if (Array.isArray(rawVal)) {
          if (rawVal.length === 0) continue;
          clauses.push({ key, operator: 'in', value: rawVal });
        } else if (typeof rawVal === 'boolean') {
          clauses.push({ key, operator: 'bool', value: rawVal });
        } else {
          clauses.push({ key, operator: 'eq', value: rawVal });
        }
      }
      return { logic: 'AND', clauses };
    }

    throw new BadRequestException('Filters must be a JSON object or array');
  }

  private compileGroup(
    group: FilterGroupClause,
    allowedDefs: Map<string, AllowedDefinitionMeta>,
    depth: number,
    state: { clauseCount: number },
    appliedClauses: FilterClause[],
    allowUnregisteredLegacyKeys: boolean,
  ): Prisma.ListingWhereInput {
    if (depth >= FILTER_SECURITY_LIMITS.MAX_NESTING_DEPTH) {
      throw new BadRequestException(
        `Filter nesting exceeds maximum depth of ${FILTER_SECURITY_LIMITS.MAX_NESTING_DEPTH}`,
      );
    }

    if (group.logic !== 'AND' && group.logic !== 'OR') {
      throw new BadRequestException(`Unsupported filter logic operator: ${String(group.logic)}`);
    }

    const compiledItems: Prisma.ListingWhereInput[] = [];

    for (const item of group.clauses) {
      if (!item || typeof item !== 'object') {
        throw new BadRequestException('Malformed filter clause');
      }

      if ('logic' in item && 'clauses' in item && Array.isArray(item.clauses)) {
        const nested = this.compileGroup(
          item,
          allowedDefs,
          depth + 1,
          state,
          appliedClauses,
          allowUnregisteredLegacyKeys,
        );
        compiledItems.push(nested);
        continue;
      }

      const clause = item as FilterClause;
      state.clauseCount++;
      if (state.clauseCount > FILTER_SECURITY_LIMITS.MAX_CLAUSES) {
        throw new BadRequestException(
          `Filter query exceeds maximum allowed clauses (${FILTER_SECURITY_LIMITS.MAX_CLAUSES})`,
        );
      }

      const compiled = this.compileClause(
        clause,
        allowedDefs,
        allowUnregisteredLegacyKeys,
      );
      appliedClauses.push(clause);
      compiledItems.push(compiled);
    }

    if (compiledItems.length === 0) {
      return {};
    }

    return group.logic === 'OR'
      ? { OR: compiledItems }
      : { AND: compiledItems };
  }

  private compileClause(
    clause: FilterClause,
    allowedDefs: Map<string, AllowedDefinitionMeta>,
    allowUnregisteredLegacyKeys: boolean,
  ): Prisma.ListingWhereInput {
    const key = typeof clause.key === 'string' ? clause.key.trim() : '';
    if (!key || !FILTER_SECURITY_LIMITS.KEY_REGEX.test(key)) {
      throw new BadRequestException(`Invalid filter key: "${String(clause.key)}"`);
    }

    const def = allowedDefs.get(key);
    if (!def && !allowUnregisteredLegacyKeys) {
      throw new BadRequestException(
        `Filter "${key}" is not supported for the selected category`,
      );
    }

    const operator: FilterOperator =
      (clause.operator as FilterOperator) ||
      ((def?.defaultOperator as FilterOperator) ?? 'eq');

    if (!this.operatorSet.has(operator)) {
      throw new BadRequestException(`Unsupported filter operator: "${operator}"`);
    }

    if (
      def &&
      def.allowedOperators.length > 0 &&
      !def.allowedOperators.includes(operator)
    ) {
      // Allow eq as safe fallback for bool, and in/eq interoperability when safe
      const compatible =
        (operator === 'eq' && def.allowedOperators.includes('bool')) ||
        (operator === 'bool' && def.allowedOperators.includes('eq')) ||
        (operator === 'eq' && def.allowedOperators.includes('in')) ||
        (operator === 'gte' && def.allowedOperators.includes('between')) ||
        (operator === 'lte' && def.allowedOperators.includes('between'));
      if (!compatible) {
        throw new BadRequestException(
          `Operator "${operator}" is not allowed for filter "${key}"`,
        );
      }
    }

    const dataType = def?.dataType ?? this.inferDataType(clause);

    // Compile against normalized indexed listing_attributes table
    switch (operator) {
      case 'exists': {
        const shouldExist = clause.value !== false && clause.value !== 'false';
        return shouldExist
          ? { normalizedAttributes: { some: { attributeKey: key } } }
          : { normalizedAttributes: { none: { attributeKey: key } } };
      }

      case 'bool': {
        const boolVal = this.parseBoolean(clause.value, key);
        return {
          normalizedAttributes: {
            some: { attributeKey: key, valueBoolean: boolVal },
          },
        };
      }

      case 'eq': {
        if (dataType === 'boolean') {
          const boolVal = this.parseBoolean(clause.value, key);
          return {
            normalizedAttributes: {
              some: { attributeKey: key, valueBoolean: boolVal },
            },
          };
        }
        if (dataType === 'number') {
          const numVal = this.parseNumber(clause.value, key);
          return {
            normalizedAttributes: {
              some: { attributeKey: key, valueNumber: new Prisma.Decimal(numVal) },
            },
          };
        }
        const strVal = this.parseString(clause.value, key);
        return {
          normalizedAttributes: {
            some: {
              attributeKey: key,
              OR: [
                { valueText: { equals: strVal, mode: 'insensitive' } },
                { valueArray: { has: strVal } },
              ],
            },
          },
        };
      }

      case 'neq': {
        if (dataType === 'number') {
          const numVal = this.parseNumber(clause.value, key);
          return {
            normalizedAttributes: {
              some: {
                attributeKey: key,
                NOT: { valueNumber: new Prisma.Decimal(numVal) },
              },
            },
          };
        }
        const strVal = this.parseString(clause.value, key);
        return {
          normalizedAttributes: {
            some: {
              attributeKey: key,
              NOT: { valueText: { equals: strVal, mode: 'insensitive' } },
            },
          },
        };
      }

      case 'gt':
      case 'lt':
      case 'gte':
      case 'lte': {
        const raw = clause.value ?? (operator === 'gte' || operator === 'gt' ? clause.min : clause.max);
        if (dataType === 'date') {
          const dateVal = this.parseDate(raw, key);
          return {
            normalizedAttributes: {
              some: { attributeKey: key, valueDate: { [operator]: dateVal } },
            },
          };
        }
        const numVal = this.parseNumber(raw, key);
        return {
          normalizedAttributes: {
            some: {
              attributeKey: key,
              valueNumber: { [operator]: new Prisma.Decimal(numVal) },
            },
          },
        };
      }

      case 'between': {
        const minRaw =
          clause.min ??
          (Array.isArray(clause.value) ? clause.value[0] : undefined);
        const maxRaw =
          clause.max ??
          (Array.isArray(clause.value) ? clause.value[1] : undefined);

        if (minRaw === undefined && maxRaw === undefined) {
          throw new BadRequestException(
            `Filter "${key}" with operator "between" requires min and/or max`,
          );
        }

        if (dataType === 'date') {
          const dateRange: Prisma.DateTimeNullableFilter = {};
          if (minRaw !== undefined && minRaw !== '') dateRange.gte = this.parseDate(minRaw, key);
          if (maxRaw !== undefined && maxRaw !== '') dateRange.lte = this.parseDate(maxRaw, key);
          return {
            normalizedAttributes: {
              some: { attributeKey: key, valueDate: dateRange },
            },
          };
        }

        const numRange: Prisma.DecimalNullableFilter = {};
        if (minRaw !== undefined && minRaw !== '') {
          numRange.gte = new Prisma.Decimal(this.parseNumber(minRaw, key));
        }
        if (maxRaw !== undefined && maxRaw !== '') {
          numRange.lte = new Prisma.Decimal(this.parseNumber(maxRaw, key));
        }
        if (
          numRange.gte !== undefined &&
          numRange.lte !== undefined &&
          Number(numRange.gte) > Number(numRange.lte)
        ) {
          throw new BadRequestException(
            `Filter "${key}" min value cannot exceed max value`,
          );
        }

        return {
          normalizedAttributes: {
            some: { attributeKey: key, valueNumber: numRange },
          },
        };
      }

      case 'in': {
        const arr = this.parseArray(clause.value, key);
        if (dataType === 'number') {
          const nums = arr.map((v) => new Prisma.Decimal(this.parseNumber(v, key)));
          return {
            normalizedAttributes: {
              some: { attributeKey: key, valueNumber: { in: nums } },
            },
          };
        }
        const strs = arr.map((v) => this.parseString(v, key));
        return {
          normalizedAttributes: {
            some: {
              attributeKey: key,
              OR: [
                { valueText: { in: strs, mode: 'insensitive' } },
                { valueArray: { hasSome: strs } },
              ],
            },
          },
        };
      }

      case 'not_in': {
        const arr = this.parseArray(clause.value, key);
        const strs = arr.map((v) => this.parseString(v, key));
        return {
          normalizedAttributes: {
            none: {
              attributeKey: key,
              valueText: { in: strs, mode: 'insensitive' },
            },
          },
        };
      }

      case 'contains': {
        const strVal = this.parseString(clause.value, key);
        return {
          normalizedAttributes: {
            some: {
              attributeKey: key,
              valueText: { contains: strVal, mode: 'insensitive' },
            },
          },
        };
      }
    }
  }

  private inferDataType(clause: FilterClause): string {
    if (clause.operator === 'bool' || typeof clause.value === 'boolean') return 'boolean';
    if (
      clause.operator === 'between' ||
      clause.operator === 'gt' ||
      clause.operator === 'lt' ||
      clause.operator === 'gte' ||
      clause.operator === 'lte' ||
      typeof clause.value === 'number'
    ) {
      return 'number';
    }
    return 'string';
  }

  private parseNumber(val: unknown, key: string): number {
    const num = Number(val);
    if (!Number.isFinite(num)) {
      throw new BadRequestException(`Filter "${key}" expects a valid numeric value`);
    }
    return num;
  }

  private parseBoolean(val: unknown, key: string): boolean {
    if (typeof val === 'boolean') return val;
    if (val === 'true' || val === '1' || val === 1) return true;
    if (val === 'false' || val === '0' || val === 0) return false;
    throw new BadRequestException(`Filter "${key}" expects a boolean value`);
  }

  private parseString(val: unknown, key: string): string {
    if (val === null || val === undefined) {
      throw new BadRequestException(`Filter "${key}" requires a string value`);
    }
    const str = String(val).trim();
    if (!str || str.length > FILTER_SECURITY_LIMITS.MAX_STRING_VALUE_LENGTH) {
      throw new BadRequestException(
        `Filter "${key}" value must be between 1 and ${FILTER_SECURITY_LIMITS.MAX_STRING_VALUE_LENGTH} characters`,
      );
    }
    return str;
  }

  private parseDate(val: unknown, key: string): Date {
    const d = new Date(String(val));
    if (Number.isNaN(d.getTime())) {
      throw new BadRequestException(`Filter "${key}" expects a valid ISO date`);
    }
    return d;
  }

  private parseArray(val: unknown, key: string): unknown[] {
    const arr = Array.isArray(val) ? val : [val];
    if (arr.length === 0) {
      throw new BadRequestException(`Filter "${key}" requires at least one value`);
    }
    if (arr.length > FILTER_SECURITY_LIMITS.MAX_IN_VALUES) {
      throw new BadRequestException(
        `Filter "${key}" exceeds max values (${FILTER_SECURITY_LIMITS.MAX_IN_VALUES})`,
      );
    }
    return arr;
  }
}
