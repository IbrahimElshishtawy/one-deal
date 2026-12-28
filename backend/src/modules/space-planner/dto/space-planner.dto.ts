import {
  IsArray,
  IsBoolean,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import {
  SpaceProjectStatus,
  SpaceRoomShape,
  SpaceShoppingItemStatus,
} from '@prisma/client';

export class CreateSpaceProjectDto {
  @IsString()
  @MaxLength(200)
  name!: string;

  @IsOptional()
  @IsString()
  @MaxLength(1500)
  description?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  projectType?: string;

  @IsOptional()
  @IsString()
  @MaxLength(60)
  roomType?: string;

  @IsOptional()
  @IsString()
  @MaxLength(600)
  coverImageUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(60)
  designStyle?: string;

  @IsOptional()
  colorPaletteJson?: Record<string, any>;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  budgetMin?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  budgetMax?: number;

  @IsOptional()
  @IsString()
  @MaxLength(30)
  budgetFlexibility?: string;

  @IsOptional()
  @IsEnum(SpaceRoomShape)
  roomShape?: SpaceRoomShape;

  @Type(() => Number)
  @IsNumber()
  @Min(50)
  @Max(5000)
  widthCm!: number;

  @Type(() => Number)
  @IsNumber()
  @Min(50)
  @Max(5000)
  lengthCm!: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(150)
  @Max(1000)
  heightCm?: number;

  @IsOptional()
  @IsString()
  @MaxLength(10)
  displayUnit?: string;

  @IsOptional()
  openingsJson?: any[];

  @IsOptional()
  @IsString()
  @MaxLength(128)
  idempotencyKey?: string;
}

export class UpdateSpaceProjectDto {
  @IsOptional()
  @IsString()
  @MaxLength(200)
  name?: string;

  @IsOptional()
  @IsString()
  @MaxLength(1500)
  description?: string;

  @IsOptional()
  @IsString()
  @MaxLength(60)
  designStyle?: string;

  @IsOptional()
  colorPaletteJson?: Record<string, any>;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  budgetMin?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  budgetMax?: number;

  @IsOptional()
  @IsEnum(SpaceProjectStatus)
  status?: SpaceProjectStatus;
}

export class RoomElementInputDto {
  @IsOptional()
  @IsUUID()
  id?: string;

  @IsOptional()
  @IsUUID()
  listingId?: string;

  @IsString()
  @MaxLength(60)
  objectType!: string;

  @IsString()
  @MaxLength(150)
  label!: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  assetRef?: string;

  @Type(() => Number)
  @IsNumber()
  posXCm!: number;

  @Type(() => Number)
  @IsNumber()
  posYCm!: number;

  @Type(() => Number)
  @IsNumber()
  @Min(5)
  @Max(2000)
  widthCm!: number;

  @Type(() => Number)
  @IsNumber()
  @Min(5)
  @Max(2000)
  depthCm!: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  heightCm?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  rotationDeg?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  scaleX?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  scaleY?: number;

  @IsOptional()
  @IsInt()
  layerOrder?: number;

  @IsOptional()
  @IsBoolean()
  isEstimated?: boolean;
}

export class SaveRoomLayoutDto {
  @IsInt()
  @Min(1)
  expectedVersion!: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(100)
  gridSizeCm?: number;

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => RoomElementInputDto)
  elements!: RoomElementInputDto[];
}

export class CustomizeReadyDesignDto {
  @IsUUID()
  lookDesignId!: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  projectName?: string;
}

export class AddProjectShoppingItemDto {
  @IsUUID()
  listingId!: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(100)
  quantity?: number;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  selectedVariant?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  notes?: string;
}

export class UpdateProjectShoppingItemDto {
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(100)
  quantity?: number;

  @IsOptional()
  @IsEnum(SpaceShoppingItemStatus)
  status?: SpaceShoppingItemStatus;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  notes?: string;
}

export class CreateMultiStoreQuotesDto {
  @IsArray()
  @IsUUID(undefined, { each: true })
  itemIds!: string[];

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;

  @IsString()
  @MaxLength(128)
  idempotencyKey!: string;
}
