import { UnifiedTransactionStatus } from '@prisma/client';
import { validateWorkflowGraph } from './workflow-validator';

describe('validateWorkflowGraph', () => {
  it('accepts a valid workflow graph with reachable terminal step', () => {
    const result = validateWorkflowGraph(
      [
        {
          stepKey: 'inquiry',
          nameEn: 'Inquiry',
          nameAr: 'استفسار',
          sortOrder: 1,
          mappedMainStatus: UnifiedTransactionStatus.INITIATED,
          responsibleRoles: ['BUYER'],
        },
        {
          stepKey: 'completed',
          nameEn: 'Completed',
          nameAr: 'مكتمل',
          sortOrder: 2,
          mappedMainStatus: UnifiedTransactionStatus.COMPLETED,
          isTerminal: true,
          responsibleRoles: ['BUYER'],
        },
      ],
      [
        {
          fromStepKey: 'inquiry',
          toStepKey: 'completed',
          actionKey: 'complete',
          labelEn: 'Complete',
          labelAr: 'إتمام',
          allowedRoles: ['BUYER'],
        },
      ],
    );

    expect(result.valid).toBe(true);
    expect(result.initialStepKey).toBe('inquiry');
    expect(result.errors).toHaveLength(0);
  });

  it('rejects unreachable steps from initial step', () => {
    const result = validateWorkflowGraph(
      [
        {
          stepKey: 'start',
          nameEn: 'Start',
          nameAr: 'بداية',
          sortOrder: 1,
          mappedMainStatus: UnifiedTransactionStatus.INITIATED,
          responsibleRoles: ['BUYER'],
        },
        {
          stepKey: 'orphan',
          nameEn: 'Orphan',
          nameAr: 'معزول',
          sortOrder: 2,
          mappedMainStatus: UnifiedTransactionStatus.NEGOTIATING,
          responsibleRoles: ['SELLER'],
        },
        {
          stepKey: 'done',
          nameEn: 'Done',
          nameAr: 'منتهي',
          sortOrder: 3,
          mappedMainStatus: UnifiedTransactionStatus.COMPLETED,
          isTerminal: true,
          responsibleRoles: ['BUYER'],
        },
      ],
      [
        {
          fromStepKey: 'start',
          toStepKey: 'done',
          actionKey: 'finish',
          labelEn: 'Finish',
          labelAr: 'إنهاء',
          allowedRoles: ['BUYER'],
        },
        {
          fromStepKey: 'orphan',
          toStepKey: 'done',
          actionKey: 'orphan_finish',
          labelEn: 'Orphan Finish',
          labelAr: 'إنهاء معزول',
          allowedRoles: ['SELLER'],
        },
      ],
    );

    expect(result.valid).toBe(false);
    expect(
      result.errors.some((e) => e.includes('Step "orphan" is unreachable')),
    ).toBe(true);
  });

  it('rejects dead-end cycles that cannot reach any terminal step', () => {
    const result = validateWorkflowGraph(
      [
        {
          stepKey: 'start',
          nameEn: 'Start',
          nameAr: 'بداية',
          sortOrder: 1,
          mappedMainStatus: UnifiedTransactionStatus.INITIATED,
          responsibleRoles: ['BUYER'],
        },
        {
          stepKey: 'loop_a',
          nameEn: 'Loop A',
          nameAr: 'حلقة أ',
          sortOrder: 2,
          mappedMainStatus: UnifiedTransactionStatus.NEGOTIATING,
          responsibleRoles: ['BUYER'],
        },
        {
          stepKey: 'loop_b',
          nameEn: 'Loop B',
          nameAr: 'حلقة ب',
          sortOrder: 3,
          mappedMainStatus: UnifiedTransactionStatus.OFFER_PENDING,
          responsibleRoles: ['SELLER'],
        },
        {
          stepKey: 'done',
          nameEn: 'Done',
          nameAr: 'منتهي',
          sortOrder: 4,
          mappedMainStatus: UnifiedTransactionStatus.COMPLETED,
          isTerminal: true,
          responsibleRoles: ['BUYER'],
        },
      ],
      [
        {
          fromStepKey: 'start',
          toStepKey: 'loop_a',
          actionKey: 'go_a',
          labelEn: 'Go A',
          labelAr: 'أ',
          allowedRoles: ['BUYER'],
        },
        {
          fromStepKey: 'loop_a',
          toStepKey: 'loop_b',
          actionKey: 'go_b',
          labelEn: 'Go B',
          labelAr: 'ب',
          allowedRoles: ['BUYER'],
        },
        {
          fromStepKey: 'loop_b',
          toStepKey: 'loop_a',
          actionKey: 'back_a',
          labelEn: 'Back A',
          labelAr: 'رجوع أ',
          allowedRoles: ['SELLER'],
        },
      ],
    );

    expect(result.valid).toBe(false);
    expect(
      result.errors.some((e) =>
        e.includes('No terminal step is reachable from initial step'),
      ),
    ).toBe(true);
    expect(
      result.errors.some((e) =>
        e.includes('cannot reach any terminal step (dead-end cycle)'),
      ),
    ).toBe(true);
  });

  it('rejects duplicate sortOrder and terminal initial step', () => {
    const result = validateWorkflowGraph(
      [
        {
          stepKey: 'start',
          nameEn: 'Start',
          nameAr: 'بداية',
          sortOrder: 1,
          mappedMainStatus: UnifiedTransactionStatus.COMPLETED,
          isTerminal: true,
          responsibleRoles: ['BUYER'],
        },
        {
          stepKey: 'second',
          nameEn: 'Second',
          nameAr: 'ثاني',
          sortOrder: 1,
          mappedMainStatus: UnifiedTransactionStatus.IN_PROGRESS,
          responsibleRoles: ['SELLER'],
        },
      ],
      [],
    );

    expect(result.valid).toBe(false);
    expect(
      result.errors.some((e) => e.includes('Duplicate sortOrder 1')),
    ).toBe(true);
    expect(
      result.errors.some((e) =>
        e.includes('Initial step "start" cannot be marked as terminal'),
      ),
    ).toBe(true);
  });
});
