import { ApiPropertyOptional } from '@nestjs/swagger';
import { BuyerInterestStatus } from '@prisma/client';
import { IsEnum, ValidateIf } from 'class-validator';

export class UpdateInterestStatusDto {
  @ApiPropertyOptional({
    description:
      'Buyer interest stage. Pass null to reset back to UNCLASSIFIED.',
    enum: BuyerInterestStatus,
    nullable: true,
  })
  @ValidateIf((_, value) => value !== null)
  @IsEnum(BuyerInterestStatus)
  interestStatus!: BuyerInterestStatus | null;
}
