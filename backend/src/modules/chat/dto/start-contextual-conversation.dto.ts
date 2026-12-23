import { IsIn, IsNotEmpty, IsOptional, IsUUID } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export const ALLOWED_CONVERSATION_CONTEXT_TYPES = [
  'GENERAL_STORE',
  'PACKAGE',
  'SHOPPING_PLAN',
  'QUOTATION',
  'FINANCING',
  'ORDER',
  'APPOINTMENT',
] as const;

export type ConversationContextType =
  (typeof ALLOWED_CONVERSATION_CONTEXT_TYPES)[number];

export class StartContextualConversationDto {
  @ApiProperty({
    description: 'Independent Business ID (SellerBusinessProfile.id)',
  })
  @IsNotEmpty()
  @IsUUID()
  businessId!: string;

  @ApiProperty({
    enum: ALLOWED_CONVERSATION_CONTEXT_TYPES,
    example: 'GENERAL_STORE',
  })
  @IsIn(ALLOWED_CONVERSATION_CONTEXT_TYPES)
  contextType!: ConversationContextType;

  @ApiPropertyOptional({
    description:
      'Required for non-GENERAL_STORE contexts (e.g., bundleId, quotationId, orderId)',
  })
  @IsOptional()
  @IsUUID()
  contextId?: string;
}
