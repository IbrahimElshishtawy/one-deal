import { apiClient } from '../../core/api/client';

export interface WorkflowStepDto {
  id: string;
  stepKey: string;
  nameEn: string;
  nameAr: string;
  sortOrder: number;
  mappedMainStatus: string;
  isMandatory: boolean;
  isTerminal: boolean;
  allowCancellation: boolean;
  responsibleRoles: string[];
  slaHours?: number | null;
}

export interface WorkflowTransitionDto {
  id: string;
  fromStepKey: string;
  toStepKey: string;
  actionKey: string;
  labelEn: string;
  labelAr: string;
  allowedRoles: string[];
}

export interface WorkflowVersionDto {
  id: string;
  workflowDefinitionId: string;
  versionNumber: number;
  status: 'DRAFT' | 'PUBLISHED' | 'ARCHIVED';
  changelog?: string | null;
  publishedAt?: string | null;
  steps?: WorkflowStepDto[];
  transitions?: WorkflowTransitionDto[];
}

export interface WorkflowDefinitionDto {
  id: string;
  code: string;
  sectionSlug: string;
  transactionType: string;
  nameEn: string;
  nameAr: string;
  isEnabled: boolean;
  activeVersionId?: string | null;
  versions: WorkflowVersionDto[];
}

export interface WorkflowPreviewResponse {
  version: WorkflowVersionDto & { definition: WorkflowDefinitionDto };
  validation: {
    valid: boolean;
    initialStepKey: string | null;
    errors: string[];
    warnings: string[];
  };
  impact: {
    activeTransactionsRetainingPreviousVersion: number;
    policy: string;
  };
}

export interface TransactionStatusConfigDto {
  id: string;
  statusKey: string;
  labelEn: string;
  labelAr: string;
  isTerminal: boolean;
  allowedDomains: string[];
  allowedRoles: string[];
  notifyTemplate?: string | null;
}

export const transactionsApi = {
  listWorkflows: (sectionSlug?: string): Promise<WorkflowDefinitionDto[]> =>
    apiClient.get<WorkflowDefinitionDto[]>(
      '/admin/transactions/workflows',
      sectionSlug ? { sectionSlug } : undefined,
    ),

  toggleWorkflow: (id: string, isEnabled: boolean, reason: string) =>
    apiClient.patch(`/admin/transactions/workflows/${id}/toggle`, {
      isEnabled,
      reason,
    }),

  previewWorkflowVersion: (
    versionId: string,
  ): Promise<WorkflowPreviewResponse> =>
    apiClient.get<WorkflowPreviewResponse>(
      `/admin/transactions/workflows/versions/${versionId}/preview`,
    ),

  publishWorkflowVersion: (versionId: string, reason: string) =>
    apiClient.post(`/admin/transactions/workflows/versions/${versionId}/publish`, {
      reason,
    }),

  listStatusConfigs: (): Promise<TransactionStatusConfigDto[]> =>
    apiClient.get<TransactionStatusConfigDto[]>('/admin/transactions/statuses'),

  upsertStatusConfig: (
    payload: Omit<TransactionStatusConfigDto, 'id'> & { reason: string },
  ) => apiClient.put('/admin/transactions/statuses', payload),

  assignDispute: (disputeId: string, staffId: string) =>
    apiClient.post(`/admin/disputes/${disputeId}/assign`, { staffId }),

  resolveDispute: (
    disputeId: string,
    payload: {
      decision: 'FAVOR_BUYER' | 'FAVOR_SELLER' | 'SPLIT' | 'NO_ACTION';
      resolutionNotes: string;
      refundRecommended?: boolean;
    },
  ) => apiClient.post(`/admin/disputes/${disputeId}/resolve`, payload),
};
