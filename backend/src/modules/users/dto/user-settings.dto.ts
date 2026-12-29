import {
  IsArray,
  IsBoolean,
  IsIn,
  IsObject,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class UpdateUserSettingsDto {
  @ApiPropertyOptional({ enum: ['ar', 'en'], example: 'ar' })
  @IsOptional()
  @IsIn(['ar', 'en'])
  preferredLanguage?: 'ar' | 'en';

  @ApiPropertyOptional({ enum: ['system', 'light', 'dark'], example: 'dark' })
  @IsOptional()
  @IsIn(['system', 'light', 'dark'])
  preferredTheme?: 'system' | 'light' | 'dark';
}

export class UpdateBuildingMaterialsWorkspaceDto {
  @ApiPropertyOptional({ type: [Object] })
  @IsOptional()
  @IsArray()
  bmProjectLocations?: Record<string, unknown>[];

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  bmSavedSupplierIds?: string[];

  @ApiPropertyOptional({ type: [Object] })
  @IsOptional()
  @IsArray()
  bmBoqItems?: Record<string, unknown>[];

  @ApiPropertyOptional({ type: [Object] })
  @IsOptional()
  @IsArray()
  bmBudgetTargets?: Record<string, unknown>[];

  @ApiPropertyOptional({ type: Object })
  @IsOptional()
  @IsObject()
  bmSectionSettings?: Record<string, unknown>;
}

export class UpdateUserNotificationPreferencesDto {
  @ApiPropertyOptional() @IsOptional() @IsBoolean() inAppEnabled?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() pushEnabled?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() emailEnabled?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() adApproved?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() adRejected?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() adChangesRequired?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() adExpiring?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() adExpired?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() newMessage?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() newConversation?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() conversationUpdates?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() newFavorite?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() newInteraction?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() adActivity?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() verificationUpdates?: boolean;
  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  categoryPermissionUpdates?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() appointmentUpdates?: boolean;
  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  promotionalNotifications?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() systemAnnouncements?: boolean;
}

export class DeleteAccountDto {
  @ApiProperty({
    description: 'User explicitly confirms understanding deletion consequences',
  })
  @IsBoolean()
  confirmUnderstood!: boolean;

  @ApiPropertyOptional({
    description: 'Current password required if user has a password set',
  })
  @IsOptional()
  @IsString()
  @MaxLength(128)
  password?: string;

  @ApiPropertyOptional({
    description:
      'Explicit confirmation phrase ("DELETE" or "حذف") required for OTP-only accounts without a password',
  })
  @IsOptional()
  @IsString()
  @MaxLength(32)
  confirmationPhrase?: string;

  @ApiPropertyOptional({
    description: 'Optional reason for deleting the account',
  })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  reason?: string;

  @ApiPropertyOptional({
    description:
      'Must be true if user has active seller listings that will be archived on deletion',
  })
  @IsOptional()
  @IsBoolean()
  acknowledgeActiveListings?: boolean;
}
