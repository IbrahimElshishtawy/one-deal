import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsString, MaxLength, ValidateIf } from 'class-validator';

export class UpsertPrivateNoteDto {
  @ApiPropertyOptional({
    description:
      'Private buyer note (1-1000 chars). Pass null or empty string to delete.',
    maxLength: 1000,
    nullable: true,
  })
  @ValidateIf((_, value) => value !== null && value !== undefined)
  @IsString()
  @MaxLength(1000)
  note!: string | null;
}
