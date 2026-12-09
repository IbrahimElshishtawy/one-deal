import {
  IsBoolean,
  IsEmail,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class UpdateAuthPolicyDto {
  @IsOptional()
  @IsBoolean()
  registrationEnabled?: boolean;

  @IsOptional()
  @IsBoolean()
  phoneOtpLoginEnabled?: boolean;

  @IsOptional()
  @IsBoolean()
  passwordLoginEnabled?: boolean;

  @IsOptional()
  @IsBoolean()
  emailVerificationRequired?: boolean;

  @IsOptional()
  @IsBoolean()
  phoneVerificationRequired?: boolean;

  @IsOptional()
  @IsBoolean()
  socialLoginGoogleEnabled?: boolean;

  @IsOptional()
  @IsBoolean()
  socialLoginAppleEnabled?: boolean;

  @IsOptional()
  @IsInt()
  @Min(6)
  @Max(128)
  passwordMinLength?: number;

  @IsOptional()
  @IsBoolean()
  passwordRequireUppercase?: boolean;

  @IsOptional()
  @IsBoolean()
  passwordRequireLowercase?: boolean;

  @IsOptional()
  @IsBoolean()
  passwordRequireNumber?: boolean;

  @IsOptional()
  @IsBoolean()
  passwordRequireSymbol?: boolean;

  @IsOptional()
  @IsInt()
  @Min(5)
  @Max(120)
  accessTokenTtlMinutes?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(90)
  refreshTokenTtlDays?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(20)
  maxActiveSessionsPerUser?: number;

  @IsOptional()
  @IsInt()
  @Min(3)
  @Max(20)
  maxFailedLoginAttempts?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(1440)
  lockoutDurationMinutes?: number;

  @IsOptional()
  @IsBoolean()
  authMaintenanceMode?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  authMaintenanceMessageAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  authMaintenanceMessageEn?: string;

  @IsOptional()
  @IsBoolean()
  securityNotificationsEnabled?: boolean;

  @IsOptional()
  @IsBoolean()
  discloseBlockReasonToUser?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  defaultSuspensionReasonAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  defaultSuspensionReasonEn?: string;

  @IsOptional()
  @IsEmail()
  @MaxLength(160)
  supportContactEmail?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  supportContactPhone?: string;

  @IsOptional()
  @IsString()
  @MaxLength(300)
  supportContactUrl?: string;
}
