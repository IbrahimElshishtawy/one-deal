import {
  ArrayMaxSize,
  IsArray,
  IsBoolean,
  IsEmail,
  IsIn,
  IsLatitude,
  IsLongitude,
  IsObject,
  IsOptional,
  IsString,
  MaxLength,
  MinLength,
} from 'class-validator';

export class UpdateBusinessProfileDto {
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(150)
  businessName?: string;

  @IsOptional()
  @IsIn(['individual', 'company'])
  businessType?: 'individual' | 'company';

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  description?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  logoUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  coverImageUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(25)
  contactPhone?: string;

  @IsOptional()
  @IsEmail()
  @MaxLength(255)
  contactEmail?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  country?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  city?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  district?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  address?: string;

  @IsOptional()
  @IsLatitude()
  latitude?: number;

  @IsOptional()
  @IsLongitude()
  longitude?: number;

  @IsOptional()
  @IsObject()
  workingHours?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  socialLinks?: Record<string, string>;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  websiteUrl?: string;
}

export class UpdateCategorySettingsDto {
  @IsIn([
    'real-estate',
    'building-materials',
    'home-services',
    'home-appliances',
    'cars',
    'fashion',
  ])
  categorySlug!: string;

  @IsObject()
  settings!: Record<string, unknown>;
}

export class UpdateNotificationPreferencesDto {
  @IsOptional() @IsBoolean() inAppEnabled?: boolean;
  @IsOptional() @IsBoolean() pushEnabled?: boolean;
  @IsOptional() @IsBoolean() emailEnabled?: boolean;
  @IsOptional() @IsBoolean() adApproved?: boolean;
  @IsOptional() @IsBoolean() adRejected?: boolean;
  @IsOptional() @IsBoolean() adChangesRequired?: boolean;
  @IsOptional() @IsBoolean() adExpiring?: boolean;
  @IsOptional() @IsBoolean() adExpired?: boolean;
  @IsOptional() @IsBoolean() newMessage?: boolean;
  @IsOptional() @IsBoolean() newConversation?: boolean;
  @IsOptional() @IsBoolean() conversationUpdates?: boolean;
  @IsOptional() @IsBoolean() newFavorite?: boolean;
  @IsOptional() @IsBoolean() newInteraction?: boolean;
  @IsOptional() @IsBoolean() adActivity?: boolean;
  @IsOptional() @IsBoolean() verificationUpdates?: boolean;
  @IsOptional() @IsBoolean() categoryPermissionUpdates?: boolean;
  @IsOptional() @IsBoolean() appointmentUpdates?: boolean;
  @IsOptional() @IsBoolean() promotionalNotifications?: boolean;
  @IsOptional() @IsBoolean() systemAnnouncements?: boolean;
}

export class UpdateCommunicationSettingsDto {
  @IsOptional() @IsBoolean() allowMessages?: boolean;
  @IsOptional() @IsBoolean() showPhone?: boolean;
  @IsOptional() @IsBoolean() showContactOnListings?: boolean;
  @IsOptional() @IsBoolean() showEmail?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  autoWelcomeMessage?: string;

  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  @MaxLength(200, { each: true })
  quickReplies?: string[];

  @IsOptional()
  @IsIn(['public', 'limited'])
  accountVisibility?: 'public' | 'limited';

  @IsOptional()
  @IsIn(['public', 'hidden'])
  businessProfileVisibility?: 'public' | 'hidden';

  @IsOptional()
  @IsIn(['all', 'verified_only', 'hidden'])
  contactVisibility?: 'all' | 'verified_only' | 'hidden';
}

export class RequestAccountClosureDto {
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  reason?: string;

  @IsBoolean()
  confirmUnderstood!: boolean;
}
