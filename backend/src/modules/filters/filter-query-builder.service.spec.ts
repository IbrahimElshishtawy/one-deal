import { BadRequestException } from '@nestjs/common';
import {
  AllowedDefinitionMeta,
  FilterQueryBuilderService,
} from './filter-query-builder.service';

describe('FilterQueryBuilderService — Operators, Nesting & Security', () => {
  let builder: FilterQueryBuilderService;
  let allowedDefs: Map<string, AllowedDefinitionMeta>;

  beforeEach(() => {
    builder = new FilterQueryBuilderService();
    allowedDefs = new Map<string, AllowedDefinitionMeta>([
      [
        'rooms',
        {
          key: 'rooms',
          dataType: 'number',
          allowedOperators: ['eq', 'neq', 'gt', 'lt', 'gte', 'lte', 'between', 'in'],
          defaultOperator: 'between',
        },
      ],
      [
        'area_sqm',
        {
          key: 'area_sqm',
          dataType: 'number',
          allowedOperators: ['between', 'gte', 'lte'],
          defaultOperator: 'between',
        },
      ],
      [
        'finishing',
        {
          key: 'finishing',
          dataType: 'string',
          allowedOperators: ['eq', 'neq', 'in', 'not_in', 'contains'],
          defaultOperator: 'in',
        },
      ],
      [
        'furnished',
        {
          key: 'furnished',
          dataType: 'boolean',
          allowedOperators: ['bool', 'eq', 'exists'],
          defaultOperator: 'bool',
        },
      ],
    ]);
  });

  it('compiles flat map with range, multi-select, and boolean filters', () => {
    const { prismaWhere, appliedClauses } = builder.buildAttributeWhere(
      {
        rooms: { min: 2, max: 4 },
        finishing: ['super_lux', 'ultra_lux'],
        furnished: true,
      },
      allowedDefs,
    );

    expect(appliedClauses).toHaveLength(3);
    expect(prismaWhere).toBeDefined();
    expect(prismaWhere?.AND).toHaveLength(3);
  });

  it('compiles nested AND/OR filter groups safely', () => {
    const { prismaWhere, appliedClauses } = builder.buildAttributeWhere(
      {
        logic: 'AND',
        clauses: [
          { key: 'area_sqm', operator: 'between', min: 100, max: 250 },
          {
            logic: 'OR',
            clauses: [
              { key: 'finishing', operator: 'eq', value: 'super_lux' },
              { key: 'furnished', operator: 'bool', value: true },
            ],
          },
        ],
      },
      allowedDefs,
    );

    expect(appliedClauses).toHaveLength(3);
    expect(prismaWhere?.AND).toHaveLength(2);
  });

  it('supports exists, not_in, and contains operators', () => {
    const { prismaWhere } = builder.buildAttributeWhere(
      [
        { key: 'furnished', operator: 'exists', value: true },
        { key: 'finishing', operator: 'not_in', value: ['core_shell'] },
        { key: 'finishing', operator: 'contains', value: 'lux' },
      ],
      allowedDefs,
    );
    expect(prismaWhere?.AND).toHaveLength(3);
  });

  it('rejects SQL injection attempts in filter keys', () => {
    expect(() =>
      builder.buildAttributeWhere(
        { "rooms'; DROP TABLE listings;--": 3 },
        allowedDefs,
      ),
    ).toThrow(BadRequestException);
  });

  it('rejects irrelevant/unregistered filter keys for the category (e.g. rooms on land)', () => {
    const landDefs = new Map<string, AllowedDefinitionMeta>([
      [
        'land_type',
        {
          key: 'land_type',
          dataType: 'string',
          allowedOperators: ['eq', 'in'],
          defaultOperator: 'eq',
        },
      ],
    ]);

    expect(() =>
      builder.buildAttributeWhere({ rooms: 3 }, landDefs),
    ).toThrow(BadRequestException);
  });

  it('rejects unsupported operators for a given attribute', () => {
    expect(() =>
      builder.buildAttributeWhere(
        [{ key: 'area_sqm', operator: 'contains', value: '120' }],
        allowedDefs,
      ),
    ).toThrow(BadRequestException);
  });

  it('rejects invalid range boundaries where min > max', () => {
    expect(() =>
      builder.buildAttributeWhere(
        { area_sqm: { min: 300, max: 100 } },
        allowedDefs,
      ),
    ).toThrow(BadRequestException);
  });

  it('rejects malformed JSON strings', () => {
    expect(() =>
      builder.buildAttributeWhere('{bad-json', allowedDefs),
    ).toThrow(BadRequestException);
  });

  it('rejects excessive filter combinations (>25 clauses)', () => {
    const clauses = Array.from({ length: 26 }, () => ({
      key: 'rooms',
      operator: 'gte' as const,
      value: 1,
    }));
    expect(() => builder.buildAttributeWhere(clauses, allowedDefs)).toThrow(
      BadRequestException,
    );
  });

  it('rejects excessive nesting depth (>3 levels)', () => {
    const deep = {
      logic: 'AND',
      clauses: [
        {
          logic: 'OR',
          clauses: [
            {
              logic: 'AND',
              clauses: [
                {
                  logic: 'OR',
                  clauses: [{ key: 'rooms', operator: 'eq', value: 3 }],
                },
              ],
            },
          ],
        },
      ],
    };
    expect(() => builder.buildAttributeWhere(deep, allowedDefs)).toThrow(
      BadRequestException,
    );
  });
});
