import { ApiProperty } from '@nestjs/swagger';
import { IsNotEmpty, IsString } from 'class-validator';
import { SocialAuthDto } from './social-auth.dto';

export class GoogleAuthDto extends SocialAuthDto {
  @ApiProperty({ description: 'Google ID token obtained from Google Sign-In' })
  @IsString()
  @IsNotEmpty()
  idToken!: string;
}
