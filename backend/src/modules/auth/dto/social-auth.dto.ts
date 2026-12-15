import {
  IsBoolean,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class SocialAuthDto {
  @ApiProperty({
    description: 'Provider ID token (Google ID Token or Apple Identity Token)',
  })
  @IsNotEmpty({ message: 'Provider ID token is required' })
  @IsString()
  idToken!: string;

  @ApiPropertyOptional({
    description: 'User-provided full name (e.g. Apple first-time sign-in)',
  })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  fullName?: string;

  @ApiPropertyOptional({
    description: 'Explicit acceptance of Terms & Conditions (required for new accounts)',
  })
  @IsOptional()
  @IsBoolean()
  acceptedTerms?: boolean;

  @ApiPropertyOptional({
    description: 'Explicit acceptance of Privacy Policy (required for new accounts)',
  })
  @IsOptional()
  @IsBoolean()
  acceptedPrivacy?: boolean;

  @ApiPropertyOptional({ example: 'v1.0' })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  termsVersion?: string;

  @ApiPropertyOptional({ example: 'v1.0' })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  privacyVersion?: string;
}
