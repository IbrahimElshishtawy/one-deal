import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsIn,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';

export class RegisterDeviceTokenDto {
  @ApiProperty({
    description: 'FCM registration token for the mobile device',
    maxLength: 1024,
  })
  @IsString()
  @IsNotEmpty({ message: 'Device token is required' })
  @MaxLength(1024, { message: 'Device token must not exceed 1024 characters' })
  token!: string;

  @ApiPropertyOptional({
    enum: ['ios', 'android'],
    default: 'android',
  })
  @IsOptional()
  @IsIn(['ios', 'android'], {
    message: 'Platform must be either ios or android',
  })
  platform?: 'ios' | 'android' = 'android';

  @ApiPropertyOptional({ description: 'Stable client device identifier', maxLength: 128 })
  @IsOptional()
  @IsString()
  @MaxLength(128)
  deviceId?: string;

  @ApiPropertyOptional({ description: 'App version string (e.g. 1.0.2+1)', maxLength: 30 })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  appVersion?: string;

  @ApiPropertyOptional({ enum: ['ar', 'en'], default: 'ar' })
  @IsOptional()
  @IsIn(['ar', 'en'])
  locale?: 'ar' | 'en' = 'ar';
}

export class UnregisterDeviceTokenDto {
  @ApiProperty({
    description: 'FCM registration token to revoke on logout',
    maxLength: 1024,
  })
  @IsString()
  @IsNotEmpty({ message: 'Device token is required' })
  @MaxLength(1024)
  token!: string;
}
