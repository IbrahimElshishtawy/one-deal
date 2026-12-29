import { describe, expect, it } from 'vitest';
import {
  isWorkflowCompatibleWithAction,
  validateTemplateSlots,
} from './uleValidation';
import type { UleTemplateSlot } from '../types/ule.types';

describe('ULE Admin Builder Validation — Phase 6', () => {
  it('accepts valid whitelisted components and rejects unknown/duplicate ones', () => {
    const valid = validateTemplateSlots([
      { componentKey: 'media_gallery', sortOrder: 0, visible: true },
      { componentKey: 'cars_vehicle_specs', sortOrder: 1, visible: true },
    ]);
    expect(valid.valid).toBe(true);
    expect(valid.errors).toHaveLength(0);

    const unknown = validateTemplateSlots([
      { componentKey: 'custom_html_script' as any, sortOrder: 0, visible: true },
    ]);
    expect(unknown.valid).toBe(false);

    const dup = validateTemplateSlots([
      { componentKey: 'pricing_block', sortOrder: 0, visible: true },
      { componentKey: 'pricing_block', sortOrder: 1, visible: true },
    ] as UleTemplateSlot[]);
    expect(dup.valid).toBe(false);
  });

  it('enforces Action-to-Workflow compatibility matrix', () => {
    expect(isWorkflowCompatibleWithAction('DIRECT_PURCHASE', 'ORDER')).toBe(true);
    expect(isWorkflowCompatibleWithAction('RENTAL_REQUEST', 'REAL_ESTATE_WORKFLOW')).toBe(true);
    expect(isWorkflowCompatibleWithAction('RENTAL_REQUEST', 'ORDER')).toBe(false);
    expect(isWorkflowCompatibleWithAction('SERVICE_BOOKING', 'LIVE_VIEWING')).toBe(false);
  });
});
