import {
  IsArray,
  IsBoolean,
  IsEnum,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
  Min,
  MinLength,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import { UnifiedTransactionStatus } from '@prisma/client';

export class GetActiveWorkflowQueryDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(60)
  sectionSlug!: string;

  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(50)
  transactionType?: string;
}

export class CreateWorkflowDefinitionDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(3)
  @MaxLength(80)
  code!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(60)
  sectionSlug!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(50)
  transactionType!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(160)
  nameEn!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(160)
  nameAr!: string;

  @IsOptional()
  @IsString()
  descriptionEn?: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string;
}

export class WorkflowStepInputDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(80)
  stepKey!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(160)
  nameEn!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(160)
  nameAr!: string;

  @IsOptional()
  @IsString()
  descriptionEn?: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string;

  @IsInt()
  @Min(0)
  sortOrder!: number;

  @IsEnum(UnifiedTransactionStatus)
  mappedMainStatus!: UnifiedTransactionStatus;

  @IsOptional()
  @IsBoolean()
  isMandatory?: boolean;

  @IsOptional()
  @IsBoolean()
  isTerminal?: boolean;

  @IsOptional()
  @IsBoolean()
  allowCancellation?: boolean;

  @IsArray()
  @IsString({ each: true })
  responsibleRoles!: string[];

  @IsOptional()
  @IsString()
  @MaxLength(80)
  requiredAction?: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  requiredDocuments?: string[];

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  approvalsRequired?: string[];

  @IsOptional()
  @IsInt()
  @Min(1)
  slaHours?: number;
}

export class WorkflowTransitionInputDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(80)
  fromStepKey!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(80)
  toStepKey!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(80)
  actionKey!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(120)
  labelEn!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(120)
  labelAr!: string;

  @IsArray()
  @IsString({ each: true })
  allowedRoles!: string[];

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  notifyEvents?: string[];
}

export class CreateWorkflowVersionDto {
  @IsOptional()
  @IsString()
  changelog?: string;

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => WorkflowStepInputDto)
  steps!: WorkflowStepInputDto[];

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => WorkflowTransitionInputDto)
  transitions!: WorkflowTransitionInputDto[];
}

export class ToggleWorkflowDto {
  @IsBoolean()
  isEnabled!: boolean;

  @IsString()
  @IsNotEmpty()
  @MinLength(5)
  reason!: string;
}

export class PublishWorkflowVersionDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(5)
  reason!: string;
}

export class UpsertTransactionStatusConfigDto {
  @IsEnum(UnifiedTransactionStatus)
  statusKey!: UnifiedTransactionStatus;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(100)
  labelEn!: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(2)
  @MaxLength(100)
  labelAr!: string;

  @IsBoolean()
  isTerminal!: boolean;

  @IsArray()
  @IsString({ each: true })
  allowedDomains!: string[];

  @IsArray()
  @IsString({ each: true })
  allowedRoles!: string[];

  @IsOptional()
  @IsString()
  @MaxLength(80)
  notifyTemplate?: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(5)
  reason!: string;
}
