import { ApiProperty } from '@nestjs/swagger';
import { ArrayMaxSize, ArrayMinSize, IsArray, IsUUID } from 'class-validator';

export class CompareListingsDto {
  @ApiProperty({
    description: '2 to 4 listing UUIDs to compare side by side',
    type: [String],
    minItems: 2,
    maxItems: 4,
  })
  @IsArray()
  @ArrayMinSize(2)
  @ArrayMaxSize(8)
  @IsUUID('all', { each: true })
  listingIds!: string[];
}
