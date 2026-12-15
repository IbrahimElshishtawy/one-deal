import {
  IsBoolean,
  IsIn,
  IsNotEmpty,
  IsOptional,
  IsString,
  Length,
  Matches,
  MaxLength,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class VerifyOtpDto {
  @ApiProperty({
    example: '+201012345678',
    description: 'Egyptian mobile phone number',
  })
  @IsNotEmpty({ message: 'Phone number is required' })
  @Matches(/^(?:\+20|0020|0)?(10|11|12|15)[0-9]{8}$/, {
    message: 'Phone number must be a valid Egyptian mobile number',
  })
  phone!: string;

  @ApiProperty({
    example: '123456',
    description: '6-digit OTP code sent via SMS or WhatsApp',
  })
  @IsNotEmpty({ message: 'OTP code is required' })
  @Length(6, 6, { message: 'OTP code must be exactly 6 digits' })
  @Matches(/^[0-9]{6}$/, { message: 'OTP code must be numeric' })
  code!: string;

  @ApiPropertyOptional({
    enum: ['login', 'register'],
    description: 'Authentication flow intent',
  })
  @IsOptional()
  @IsIn(['login', 'register'])
  intent?: 'login' | 'register';

  @ApiPropertyOptional({
    example: 'أحمد محمد',
    description: 'User-provided display name for new registrations',
  })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  fullName?: string;

  @ApiPropertyOptional({
    example: 'user@example.com',
    description: 'Optional email address (requires separate verification)',
  })
  @IsOptional()
  @IsString()
  @MaxLength(254)
  email?: string;

  @ApiPropertyOptional({
    description: 'Explicit acceptance of Terms & Conditions',
  })
  @IsOptional()
  @IsBoolean()
  acceptedTerms?: boolean;

  @ApiPropertyOptional({
    description: 'Explicit acceptance of Privacy Policy',
  })
  @IsOptional()
  @IsBoolean()
  acceptedPrivacy?: boolean;

  @ApiPropertyOptional({
    example: 'v1.0',
    description: 'Accepted Terms & Conditions document version',
  })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  termsVersion?: string;

  @ApiPropertyOptional({
    example: 'v1.0',
    description: 'Accepted Privacy Policy document version',
  })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  privacyVersion?: string;
}
