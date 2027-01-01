import {
  Controller,
  Get,
  Post,
  Delete,
  Param,
  Query,
  Body,
  UseGuards,
  Req,
  ParseUUIDPipe,
} from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../auth/guards/jwt-auth.guard';
import {
  RateLimit,
  RateLimitGuard,
} from '../../../core/guards/rate-limit.guard';
import { ReelsFeedService } from '../services/reels-feed.service';
import {
  RecordReelViewDto,
  CreateReelCommentDto,
  ReelCommentsQueryDto,
  ReelsFeedQueryDto,
  SavedReelsQueryDto,
} from '../dto/reels.dto';

@ApiTags('Reels Feed & Interactions')
@Controller('reels')
export class ReelsFeedController {
  constructor(private readonly reelsFeedService: ReelsFeedService) {}

  @Get('feed')
  @ApiOperation({ summary: 'Cursor-paginated discovery/following reels feed' })
  getFeed(@Req() req: any, @Query() query: ReelsFeedQueryDto) {
    return this.reelsFeedService.listFeed({
      viewerUserId: req.user?.sub ?? req.user?.id,
      sectionSlug: query.sectionSlug,
      accountId: query.accountId,
      followingOnly: query.following === 'true',
      cursor: query.cursor,
      limit: query.limit,
    });
  }

  @Get('saved')
  @UseGuards(JwtAuthGuard, RateLimitGuard)
  @RateLimit(60, 60, { bucketKey: 'reels:saved' })
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'List the authenticated user saved reels' })
  getSavedReels(@Req() req: any, @Query() query: SavedReelsQueryDto) {
    return this.reelsFeedService.listSavedReels({
      userId: req.user.sub ?? req.user.id,
      sectionSlug: query.sectionSlug,
      cursor: query.cursor,
      limit: query.limit,
    });
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get single published reel details' })
  getReelById(@Param('id', ParseUUIDPipe) id: string, @Req() req: any) {
    return this.reelsFeedService.getReelById(id, req.user?.sub ?? req.user?.id);
  }

  @Post(':id/like')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Toggle like on a reel' })
  toggleLike(@Param('id', ParseUUIDPipe) id: string, @Req() req: any) {
    return this.reelsFeedService.toggleLike(id, req.user.sub ?? req.user.id);
  }

  @Post(':id/save')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Toggle save/bookmark on a reel' })
  toggleSave(@Param('id', ParseUUIDPipe) id: string, @Req() req: any) {
    return this.reelsFeedService.toggleSave(id, req.user.sub ?? req.user.id);
  }

  @Post(':id/view')
  @UseGuards(RateLimitGuard)
  @RateLimit(30, 60, { anonymousLimit: 20, bucketKey: 'reels:view' })
  @ApiOperation({ summary: 'Record reel view event (daily unique tracking)' })
  recordView(
    @Param('id', ParseUUIDPipe) id: string,
    @Req() req: any,
    @Body() body: RecordReelViewDto,
  ) {
    const viewerKey = req.user?.sub ?? req.user?.id ?? req.ip ?? 'anonymous';
    return this.reelsFeedService.recordView(
      id,
      String(viewerKey),
      body.watchDurationMs ?? 0,
      body.completed ?? false,
    );
  }

  @Post(':id/share')
  @UseGuards(RateLimitGuard)
  @RateLimit(20, 60, { anonymousLimit: 10, bucketKey: 'reels:share' })
  @ApiOperation({ summary: 'Increment reel share counter' })
  recordShare(@Param('id', ParseUUIDPipe) id: string) {
    return this.reelsFeedService.recordShare(id);
  }

  @Get(':id/comments')
  @ApiOperation({ summary: 'List paginated top-level comments and replies' })
  listComments(
    @Param('id', ParseUUIDPipe) id: string,
    @Query() query: ReelCommentsQueryDto,
  ) {
    return this.reelsFeedService.listComments(
      id,
      query.page ?? 1,
      query.limit ?? 20,
    );
  }

  @Post(':id/comments')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Create comment or reply on a reel' })
  createComment(
    @Param('id', ParseUUIDPipe) id: string,
    @Req() req: any,
    @Body() body: CreateReelCommentDto,
  ) {
    return this.reelsFeedService.createComment(
      id,
      req.user.sub ?? req.user.id,
      body.body,
      body.parentCommentId,
    );
  }

  @Delete('comments/:commentId')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Soft-delete own comment on a reel' })
  deleteComment(
    @Param('commentId', ParseUUIDPipe) commentId: string,
    @Req() req: any,
  ) {
    return this.reelsFeedService.deleteComment(
      commentId,
      req.user.sub ?? req.user.id,
    );
  }
}
