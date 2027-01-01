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

@ApiTags('Reels Feed & Interactions')
@Controller('reels')
export class ReelsFeedController {
  constructor(private readonly reelsFeedService: ReelsFeedService) {}

  @Get('feed')
  @ApiOperation({ summary: 'Cursor-paginated discovery/following reels feed' })
  getFeed(
    @Req() req: any,
    @Query('sectionSlug') sectionSlug?: string,
    @Query('accountId') accountId?: string,
    @Query('following') following?: string,
    @Query('cursor') cursor?: string,
    @Query('limit') limit?: string,
  ) {
    return this.reelsFeedService.listFeed({
      viewerUserId: req.user?.sub ?? req.user?.id,
      sectionSlug,
      accountId,
      followingOnly: following === 'true',
      cursor,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get single published reel details' })
  getReelById(@Param('id', ParseUUIDPipe) id: string, @Req() req: any) {
    return this.reelsFeedService.getReelById(
      id,
      req.user?.sub ?? req.user?.id,
    );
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
    @Body() body: { watchDurationMs?: number; completed?: boolean },
  ) {
    const viewerKey =
      req.user?.sub ?? req.user?.id ?? req.ip ?? 'anonymous';
    return this.reelsFeedService.recordView(
      id,
      String(viewerKey),
      Number(body?.watchDurationMs ?? 0),
      Boolean(body?.completed),
    );
  }

  @Post(':id/share')
  @ApiOperation({ summary: 'Increment reel share counter' })
  recordShare(@Param('id', ParseUUIDPipe) id: string) {
    return this.reelsFeedService.recordShare(id);
  }

  @Get(':id/comments')
  @ApiOperation({ summary: 'List paginated top-level comments and replies' })
  listComments(
    @Param('id', ParseUUIDPipe) id: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.reelsFeedService.listComments(
      id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Post(':id/comments')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Create comment or reply on a reel' })
  createComment(
    @Param('id', ParseUUIDPipe) id: string,
    @Req() req: any,
    @Body() body: { body: string; parentCommentId?: string },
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
