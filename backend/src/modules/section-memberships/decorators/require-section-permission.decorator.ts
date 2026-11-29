import { SetMetadata } from '@nestjs/common';

export const SECTION_PERMISSION_META_KEY = 'deal_one:section_permission';

export interface SectionPermissionRequirement {
  permission: string;
  sectionParam?: string;
  sectionBodyField?: string;
}

export const RequireSectionPermission = (
  permission: string,
  options?: { sectionParam?: string; sectionBodyField?: string },
) =>
  SetMetadata<string, SectionPermissionRequirement>(
    SECTION_PERMISSION_META_KEY,
    {
      permission,
      sectionParam: options?.sectionParam ?? 'sectionSlug',
      sectionBodyField: options?.sectionBodyField ?? 'sectionSlug',
    },
  );
