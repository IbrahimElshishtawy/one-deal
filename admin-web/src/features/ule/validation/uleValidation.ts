import {
  ALLOWED_WORKFLOWS_BY_ACTION,
  ULE_ALLOWED_COMPONENTS,
  type UleTemplateSlot,
} from '../types/ule.types';

export function validateTemplateSlots(slots: UleTemplateSlot[]): {
  valid: boolean;
  errors: string[];
} {
  const errors: string[] = [];
  if (!slots.length) {
    errors.push('يجب إضافة مكون واحد معتمد على الأقل قبل الحفظ أو النشر.');
    return { valid: false, errors };
  }

  const seen = new Set<string>();
  for (const slot of slots) {
    if (!(ULE_ALLOWED_COMPONENTS as readonly string[]).includes(slot.componentKey)) {
      errors.push(`المكون "${slot.componentKey}" غير مدرج في القائمة البيضاء المعتمدة.`);
    }
    if (seen.has(slot.componentKey)) {
      errors.push(`المكون "${slot.componentKey}" مكرر داخل القالب.`);
    }
    seen.add(slot.componentKey);
  }

  return { valid: errors.length === 0, errors };
}

export function isWorkflowCompatibleWithAction(
  actionType: string,
  workflowCode: string,
): boolean {
  const allowed = ALLOWED_WORKFLOWS_BY_ACTION[actionType] ?? [];
  return allowed.includes(workflowCode);
}
