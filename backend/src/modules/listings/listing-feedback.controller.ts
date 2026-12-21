import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { ListingFeedbackService } from './services/listing-feedback.service';
import {
  CreateListingCommentDto,
  CreateListingReviewDto,
  ListListingFeedbackQueryDto,
  PinCommentDto,
  SellerReviewReplyDto,
  UpdateListingCommentDto,
  UpdateListingReviewDto,
} from './dto/listing-feedback.dto';

@ApiTags('Listing Comments & Verified Reviews')
@Controller('listings/:listingId')
export class ListingFeedbackController {
  constructor(private readonly service: ListingFeedbackService) {}

  // ---- Comments ----

  @Get('comments')
  @ApiOperation({ summary: 'List approved comments & seller replies for a property' })
  listComments(
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Query() query: ListListingFeedbackQueryDto,
  ) {
    return this.service.listComments(listingId, query);
  }

  @Post('comments')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Add a comment to a property listing' })
  createComment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Body() dto: CreateListingCommentDto,
  ) {
    return this.service.createComment(user.id, listingId, dto);
  }

  @Patch('comments/:commentId')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Edit own comment' })
  updateComment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Param('commentId', ParseUUIDPipe) commentId: string,
    @Body() dto: UpdateListingCommentDto,
  ) {
    return this.service.updateOwnComment(user.id, listingId, commentId, dto);
  }

  @Delete('comments/:commentId')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Soft-delete own comment' })
  deleteComment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Param('commentId', ParseUUIDPipe) commentId: string,
  ) {
    return this.service.deleteOwnComment(user.id, listingId, commentId);
  }

  @Post('comments/:commentId/reply')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Seller official reply to a comment on own property' })
  sellerReply(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Param('commentId', ParseUUIDPipe) commentId: string,
    @Body() dto: CreateListingCommentDto,
  ) {
    return this.service.createSellerReply(user.id, listingId, commentId, dto);
  }

  @Patch('comments/:commentId/pin')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Atomically pin or unpin a comment on own property (max 1 pinned)' })
  pinComment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Param('commentId', ParseUUIDPipe) commentId: string,
    @Body() dto: PinCommentDto,
  ) {
    return this.service.pinComment(user.id, listingId, commentId, dto.pinned);
  }

  // ---- Verified Reviews ----

  @Get('reviews/eligibility')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Check server-side eligibility to submit a verified review' })
  checkEligibility(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.service.checkReviewEligibility(user.id, listingId);
  }

  @Get('reviews')
  @ApiOperation({ summary: 'List verified reviews with rating summary & star distribution' })
  listReviews(
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Query() query: ListListingFeedbackQueryDto,
  ) {
    return this.service.listReviews(listingId, query);
  }

  @Post('reviews')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Submit a verified property review (server-side eligibility enforced)' })
  createReview(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Body() dto: CreateListingReviewDto,
  ) {
    return this.service.createReview(user.id, listingId, dto);
  }

  @Patch('reviews/:reviewId')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Update own verified review' })
  updateReview(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Param('reviewId', ParseUUIDPipe) reviewId: string,
    @Body() dto: UpdateListingReviewDto,
  ) {
    return this.service.updateOwnReview(user.id, listingId, reviewId, dto);
  }

  @Post('reviews/:reviewId/reply')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Seller official reply to a verified review on own property' })
  replyToReview(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Param('reviewId', ParseUUIDPipe) reviewId: string,
    @Body() dto: SellerReviewReplyDto,
  ) {
    return this.service.replyToReview(user.id, listingId, reviewId, dto);
  }
}
