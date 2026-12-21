import {
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { Type } from 'class-transformer';

export class CreateListingCommentDto {
  @IsString()
  @MinLength(2)
  @MaxLength(2000)
  body!: string;
}

export class UpdateListingCommentDto {
  @IsString()
  @MinLength(2)
  @MaxLength(2000)
  body!: string;
}

export class PinCommentDto {
  @IsBoolean()
  pinned!: boolean;
}

export class ListListingFeedbackQueryDto {
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number = 20;

  @IsOptional()
  @IsString()
  cursor?: string;
}

export class CreateListingReviewDto {
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(5)
  rating!: number;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  comment?: string;
}

export class UpdateListingReviewDto {
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(5)
  rating?: number;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  comment?: string;
}

export class SellerReviewReplyDto {
  @IsString()
  @MinLength(2)
  @MaxLength(2000)
  reply!: string;
}

export class ModerateFeedbackDto {
  @IsIn(['approve', 'hide', 'restore', 'reject'])
  action!: 'approve' | 'hide' | 'restore' | 'reject';

  @IsString()
  @MinLength(5)
  @MaxLength(500)
  reason!: string;
}
