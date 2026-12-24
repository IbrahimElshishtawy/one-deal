import {
  WorkflowStepInputDto,
  WorkflowTransitionInputDto,
} from './dto/workflow.dto';

export interface WorkflowValidationResult {
  valid: boolean;
  initialStepKey: string | null;
  errors: string[];
  warnings: string[];
}

const VALID_ROLES = new Set(['BUYER', 'SELLER', 'ADMIN', 'SYSTEM']);

export function validateWorkflowGraph(
  steps: WorkflowStepInputDto[],
  transitions: WorkflowTransitionInputDto[],
): WorkflowValidationResult {
  const errors: string[] = [];
  const warnings: string[] = [];

  if (!steps || steps.length < 2) {
    errors.push('Workflow must define at least 2 steps.');
    return { valid: false, initialStepKey: null, errors, warnings };
  }

  const stepKeys = new Set<string>();
  const sortOrders = new Set<number>();
  const terminalKeys = new Set<string>();

  for (const step of steps) {
    if (stepKeys.has(step.stepKey)) {
      errors.push(`Duplicate stepKey detected: "${step.stepKey}".`);
    }
    stepKeys.add(step.stepKey);

    if (sortOrders.has(step.sortOrder)) {
      errors.push(
        `Duplicate sortOrder ${step.sortOrder} on step "${step.stepKey}".`,
      );
    }
    sortOrders.add(step.sortOrder);

    if (step.isTerminal) {
      terminalKeys.add(step.stepKey);
    }

    for (const role of step.responsibleRoles ?? []) {
      if (!VALID_ROLES.has(role)) {
        errors.push(
          `Invalid responsible role "${role}" on step "${step.stepKey}".`,
        );
      }
    }
  }

  if (terminalKeys.size === 0) {
    errors.push('Workflow must have at least one terminal step.');
  }

  // Deterministically identify initial step as the lowest sortOrder
  const sortedSteps = [...steps].sort((a, b) => a.sortOrder - b.sortOrder);
  const initialStep = sortedSteps[0];
  const initialStepKey = initialStep.stepKey;

  if (initialStep.isTerminal) {
    errors.push(
      `Initial step "${initialStepKey}" cannot be marked as terminal.`,
    );
  }

  const transitionActionKeys = new Set<string>();
  const adjacency = new Map<string, string[]>();
  const reverseAdjacency = new Map<string, string[]>();

  for (const key of stepKeys) {
    adjacency.set(key, []);
    reverseAdjacency.set(key, []);
  }

  for (const tr of transitions ?? []) {
    const validFrom = stepKeys.has(tr.fromStepKey);
    const validTo = stepKeys.has(tr.toStepKey);

    if (!validFrom) {
      errors.push(
        `Transition "${tr.actionKey}" references unknown fromStepKey "${tr.fromStepKey}".`,
      );
    }
    if (!validTo) {
      errors.push(
        `Transition "${tr.actionKey}" references unknown toStepKey "${tr.toStepKey}".`,
      );
    }
    if (tr.fromStepKey === tr.toStepKey) {
      warnings.push(
        `Self-loop transition "${tr.actionKey}" on step "${tr.fromStepKey}".`,
      );
    }
    if (terminalKeys.has(tr.fromStepKey)) {
      errors.push(
        `Terminal step "${tr.fromStepKey}" cannot have outgoing transition "${tr.actionKey}".`,
      );
    }

    const pairKey = `${tr.fromStepKey}::${tr.actionKey}`;
    if (transitionActionKeys.has(pairKey)) {
      errors.push(
        `Duplicate actionKey "${tr.actionKey}" from step "${tr.fromStepKey}".`,
      );
    }
    transitionActionKeys.add(pairKey);

    if (!tr.allowedRoles || tr.allowedRoles.length === 0) {
      errors.push(
        `Transition "${tr.actionKey}" from "${tr.fromStepKey}" must specify at least one allowedRole.`,
      );
    } else {
      for (const role of tr.allowedRoles) {
        if (!VALID_ROLES.has(role)) {
          errors.push(
            `Invalid allowedRole "${role}" on transition "${tr.actionKey}".`,
          );
        }
      }
    }

    if (validFrom && validTo) {
      adjacency.get(tr.fromStepKey)!.push(tr.toStepKey);
      reverseAdjacency.get(tr.toStepKey)!.push(tr.fromStepKey);
    }
  }

  // Dead-end check for non-terminal steps
  for (const step of steps) {
    if (!step.isTerminal && (adjacency.get(step.stepKey)?.length ?? 0) === 0) {
      errors.push(
        `Non-terminal step "${step.stepKey}" has no outgoing transitions (dead-end).`,
      );
    }
  }

  // Forward BFS from initial step: every step must be reachable
  const reachable = new Set<string>([initialStepKey]);
  const queue: string[] = [initialStepKey];
  while (queue.length > 0) {
    const curr = queue.shift()!;
    for (const next of adjacency.get(curr) ?? []) {
      if (!reachable.has(next)) {
        reachable.add(next);
        queue.push(next);
      }
    }
  }

  for (const step of steps) {
    if (!reachable.has(step.stepKey)) {
      errors.push(
        `Step "${step.stepKey}" is unreachable from initial step "${initialStepKey}".`,
      );
    }
  }

  // Verify at least one terminal step is reachable from initial step
  const reachableTerminals = [...terminalKeys].filter((k) => reachable.has(k));
  if (terminalKeys.size > 0 && reachableTerminals.length === 0) {
    errors.push(
      `No terminal step is reachable from initial step "${initialStepKey}".`,
    );
  }

  // Reverse BFS from terminal steps: every non-terminal step must have a path to a terminal step (prevents trap cycles)
  const canReachTerminal = new Set<string>(terminalKeys);
  const revQueue: string[] = [...terminalKeys];
  while (revQueue.length > 0) {
    const curr = revQueue.shift()!;
    for (const prev of reverseAdjacency.get(curr) ?? []) {
      if (!canReachTerminal.has(prev)) {
        canReachTerminal.add(prev);
        revQueue.push(prev);
      }
    }
  }

  for (const step of steps) {
    if (
      !step.isTerminal &&
      reachable.has(step.stepKey) &&
      !canReachTerminal.has(step.stepKey)
    ) {
      errors.push(
        `Step "${step.stepKey}" cannot reach any terminal step (dead-end cycle).`,
      );
    }
  }

  return {
    valid: errors.length === 0,
    initialStepKey,
    errors,
    warnings,
  };
}
