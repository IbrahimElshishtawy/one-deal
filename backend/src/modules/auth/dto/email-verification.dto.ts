import { IsEmail, IsNotEmpty, Length, Matches, MaxLength } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';

export class SendEmailOtpDto {
  @ApiProperty({
    example: 'user@example.com',
    description: 'Email address to verify',
  })
  @IsNotEmpty({ message: 'Email is required' })
  @IsEmail({}, { message: 'Invalid email address format' })
  @MaxLength(254)
  email!: string;
}

export class VerifyEmailOtpDto {
  @ApiProperty({
    example: 'user@example.com',
    description: 'Email address being verified',
  })
  @IsNotEmpty({ message: 'Email is required' })
  @IsEmail({}, { message: 'Invalid email address format' })
  @MaxLength(254)
  email!: string;

  @ApiProperty({
    example: '123456',
    description: '6-digit email verification code',
  })
  @IsNotEmpty({ message: 'Verification code is required' })
  @Length(6, 6, { message: 'Verification code must be 6 digits' })
  @Matches(/^[0-9]{6}$/, { message: 'Verification code must be numeric' })
  code!: string;
}
