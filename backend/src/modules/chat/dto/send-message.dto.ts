import {
  IsIn,
  IsNotEmpty,
  IsObject,
  IsOptional,
  IsString,
  MinLength,
  MaxLength,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export const ALLOWED_CLIENT_MESSAGE_TYPES = [
  'text',
  'image',
  'video',
  'product_card',
  'package_card',
  'shopping_plan_ref',
  'quotation',
  'counter_offer',
  'appointment',
  'location',
] as const;

export type ClientMessageType = (typeof ALLOWED_CLIENT_MESSAGE_TYPES)[number];

export class SendMessageDto {
  @ApiProperty({ example: 'السلام عليكم، هل السعر قابل للتفاوض؟' })
  @IsNotEmpty({ message: 'Message text cannot be empty' })
  @IsString()
  @MinLength(1, { message: 'Message must have at least 1 character' })
  @MaxLength(2000, { message: 'Message cannot exceed 2000 characters' })
  text!: string;

  @ApiPropertyOptional({
    example: 'msg-550e8400-e29b-41d4-a716-446655440000',
    description:
      'Optional client-generated idempotency key scoped to (conversationId, senderUserId) to prevent duplicate messages on retry',
  })
  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(100)
  clientMessageId?: string;

  @ApiPropertyOptional({
    enum: ALLOWED_CLIENT_MESSAGE_TYPES,
    default: 'text',
    description: 'Structured message type (system messages are forbidden from clients)',
  })
  @IsOptional()
  @IsIn(ALLOWED_CLIENT_MESSAGE_TYPES)
  messageType?: ClientMessageType;

  @ApiPropertyOptional({
    description: 'Validated JSON payload for structured commerce messages',
  })
  @IsOptional()
  @IsObject()
  payload?: Record<string, unknown>;
}
