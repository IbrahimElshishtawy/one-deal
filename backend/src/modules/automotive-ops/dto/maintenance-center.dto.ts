import {
  IsArray,
  IsBoolean,
  IsEnum,
  IsInt,
  IsNumber,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  Max,
  Min,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import {
  MaintenanceServiceMode,
  MaintenanceWorkflowStage,
  SparePartMovementType,
} from '@prisma/client';

export class InlineVehicleDto {
  @IsString()
  make!: string;

  @IsString()
  model!: string;

  @IsInt()
  @Min(1950)
  @Max(2035)
  year!: number;

  @IsOptional()
  @IsString()
  plateNumber?: string;

  @IsOptional()
  @IsString()
  vin?: string;
}

export class CreateExtendedMaintenanceRequestDto {
  @IsOptional()
  @IsUUID()
  vehicleId?: string;

  @IsOptional()
  @ValidateNested()
  @Type(() => InlineVehicleDto)
  inlineVehicleData?: InlineVehicleDto;

  @IsString()
  problemType!: string;

  @IsString()
  specialty!: string;

  @IsString()
  description!: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  attachmentUrls?: string[];

  @IsOptional()
  @IsNumber()
  latitude?: number;

  @IsOptional()
  @IsNumber()
  longitude?: number;

  @IsOptional()
  @IsString()
  locationAddress?: string;

  @IsOptional()
  @IsString()
  preferredDate?: string;

  @IsOptional()
  @IsEnum(MaintenanceServiceMode)
  serviceMode?: MaintenanceServiceMode;

  @IsOptional()
  @IsBoolean()
  isVehicleDrivable?: boolean;

  @IsOptional()
  @IsString()
  additionalNotes?: string;

  @IsOptional()
  @IsUUID()
  assignedCenterId?: string;

  @IsOptional()
  @IsArray()
  @IsUUID(undefined, { each: true })
  targetProviderIds?: string[];

  @IsOptional()
  @IsString()
  idempotencyKey?: string;

  @IsOptional()
  @IsBoolean()
  isDraft?: boolean;
}

export class TransitionWorkflowStageDto {
  @IsEnum(MaintenanceWorkflowStage)
  toStage!: MaintenanceWorkflowStage;

  @IsOptional()
  @IsString()
  reason?: string;

  @IsOptional()
  @IsUUID()
  workOrderId?: string;

  @IsOptional()
  @IsObject()
  metadata?: Record<string, unknown>;
}

export class UpsertMaintenanceCategoryDto {
  @IsString()
  slug!: string;

  @IsString()
  nameAr!: string;

  @IsString()
  nameEn!: string;

  @IsOptional()
  @IsString()
  iconKey?: string;

  @IsOptional()
  @IsString()
  group?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class UpsertTechnicianDto {
  @IsUUID()
  providerAccountId!: string;

  @IsOptional()
  @IsUUID()
  userId?: string;

  @IsString()
  name!: string;

  @IsOptional()
  @IsString()
  phone?: string;

  @IsOptional()
  @IsString()
  role?: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  specialties?: string[];

  @IsOptional()
  @IsObject()
  workingHours?: Record<string, unknown>;

  @IsOptional()
  @IsBoolean()
  isAvailable?: boolean;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class AssignWorkOrderTechnicianDto {
  @IsUUID()
  technicianId!: string;

  @IsOptional()
  @IsUUID()
  supervisorUserId?: string;

  @IsOptional()
  @IsString()
  expectedDeliveryAt?: string;
}

export class PauseWorkOrderDto {
  @IsString()
  reason!: string;

  @IsOptional()
  @IsBoolean()
  waitingForParts?: boolean;
}

export class CreateSparePartDto {
  @IsUUID()
  providerAccountId!: string;

  @IsString()
  sku!: string;

  @IsString()
  nameAr!: string;

  @IsOptional()
  @IsString()
  nameEn?: string;

  @IsOptional()
  @IsString()
  description?: string;

  @IsOptional()
  @IsString()
  manufacturer?: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  compatibleVehicles?: string[];

  @IsInt()
  @Min(0)
  quantityAvailable!: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  reorderThreshold?: number;

  @IsNumber()
  @Min(0)
  purchaseCost!: number;

  @IsNumber()
  @Min(0)
  salePrice!: number;

  @IsOptional()
  @IsString()
  supplierName?: string;
}

export class ReservePartDto {
  @IsUUID()
  partId!: string;

  @IsInt()
  @Min(1)
  quantity!: number;
}

export class AdjustStockDto {
  @IsEnum(SparePartMovementType)
  type!: SparePartMovementType;

  @IsInt()
  @Min(1)
  quantity!: number;

  @IsOptional()
  @IsString()
  notes?: string;
}

export class UpdateMaintenanceSettingsDto {
  @IsOptional()
  @Matches(/^01[0-2,5]{1}[0-9]{8}$|^\+?[0-9]{8,15}$/, {
    message: 'Invalid maintenance hotline phone number format',
  })
  maintenanceHotline?: string;

  @IsOptional()
  @IsString()
  centerNameAr?: string;

  @IsOptional()
  @IsString()
  centerNameEn?: string;

  @IsOptional()
  @IsString()
  workingHoursText?: string;

  @IsOptional()
  @IsString()
  bookingPolicy?: string;

  @IsOptional()
  @IsString()
  cancellationPolicy?: string;

  @IsOptional()
  @IsString()
  warrantyPolicy?: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  @Max(100)
  taxRatePercent?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  maxDailyBookingsPerCenter?: number;

  @IsOptional()
  @IsBoolean()
  notificationsEnabled?: boolean;
}
