import { apiClient } from '../../../core/api/client';
import type {
  UleActionPolicy,
  UleAttributeDefinition,
  UleOverviewStats,
  UlePageTemplate,
  UleTemplateSlot,
} from '../types/ule.types';

export const uleApi = {
  getOverview: () => apiClient.get<UleOverviewStats>('/admin/ule/overview'),

  listTemplates: (sectionSlug?: string) =>
    apiClient.get<UlePageTemplate[]>(
      sectionSlug
        ? `/admin/ule/templates?sectionSlug=${encodeURIComponent(sectionSlug)}`
        : '/admin/ule/templates',
    ),

  createTemplate: (payload: {
    sectionSlug: string;
    code: string;
    nameAr: string;
    nameEn: string;
    isDefault?: boolean;
    sections: UleTemplateSlot[];
    changeSummary?: string;
  }) => apiClient.post<UlePageTemplate>('/admin/ule/templates', payload),

  saveDraft: (
    templateId: string,
    payload: { sections: UleTemplateSlot[]; changeSummary?: string },
  ) => apiClient.put(`/admin/ule/templates/${templateId}/draft`, payload),

  publishTemplate: (templateId: string) =>
    apiClient.post<UlePageTemplate>(`/admin/ule/templates/${templateId}/publish`),

  rollbackTemplate: (templateId: string, targetVersionId: string, reason?: string) =>
    apiClient.post<UlePageTemplate>(`/admin/ule/templates/${templateId}/rollback`, {
      targetVersionId,
      reason,
    }),

  listAttributes: (sectionSlug?: string) =>
    apiClient.get<{ items: UleAttributeDefinition[]; pagination: { total: number } }>(
      sectionSlug
        ? `/admin/ule/attributes?sectionSlug=${encodeURIComponent(sectionSlug)}`
        : '/admin/ule/attributes',
    ),

  listActionPolicies: (sectionSlug?: string) =>
    apiClient.get<UleActionPolicy[]>(
      sectionSlug
        ? `/admin/ule/action-policies?sectionSlug=${encodeURIComponent(sectionSlug)}`
        : '/admin/ule/action-policies',
    ),

  upsertActionPolicy: (payload: {
    sectionSlug: string;
    actionType: string;
    isEnabled: boolean;
    workflowCode?: string;
  }) => apiClient.put<UleActionPolicy>('/admin/ule/action-policies', payload),

  getBuildingMaterialsMarketPrices: () =>
    apiClient.get<
      Array<{
        key: string;
        nameAr: string;
        nameEn: string;
        price: number;
        unitAr: string;
        unitEn: string;
        currency: string;
        changePercent: number;
        trend: 'up' | 'down' | 'stable';
        updatedAt: string;
      }>
    >('/market-prices/building-materials'),

  updateBuildingMaterialsMarketPrices: (
    items: Array<{
      key: string;
      nameAr: string;
      nameEn: string;
      price: number;
      unitAr: string;
      unitEn: string;
      currency?: string;
      changePercent?: number;
    }>,
  ) =>
    apiClient.put<{ syncedListingsCount: number; updatedAt: string }>(
      '/admin/market-prices/building-materials',
      { items },
    ),
};
