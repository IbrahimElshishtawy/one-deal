import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser, AuthenticatedUser } from '../auth/decorators/current-user.decorator';
import { AutomotiveActivityService } from './automotive-activity.service';
import {
  AddComparisonCarDto,
  MoveFavoriteToCollectionDto,
  RecordSearchHistoryDto,
} from './dto/automotive-ecosystem.dto';

@ApiTags('Automotive Activity')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('automotive/activity')
export class AutomotiveActivityController {
  constructor(private readonly service: AutomotiveActivityService) {}

  @Get('favorites')
  @ApiOperation({ summary: 'List automotive-scoped favorites with status and collections' })
  listFavorites(
    @CurrentUser() user: AuthenticatedUser,
    @Query('itemType') itemType?: string,
    @Query('collectionId') collectionId?: string,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.service.listFavorites(user.id, { itemType, collectionId, page, limit });
  }

  @Delete('favorites/:listingId')
  @ApiOperation({ summary: 'Remove listing from automotive favorites' })
  removeFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.service.removeFavorite(user.id, listingId);
  }

  @Post('favorites/:listingId/move-to-collection')
  @ApiOperation({ summary: 'Move favorite automotive item to a custom collection' })
  moveFavoriteToCollection(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
    @Body() body: MoveFavoriteToCollectionDto,
  ) {
    return this.service.moveFavoriteToCollection(user.id, listingId, body.collectionId);
  }

  @Get('comparisons')
  @ApiOperation({ summary: 'Get active car comparison set with spec matrix & differences' })
  getComparison(@CurrentUser() user: AuthenticatedUser) {
    return this.service.getComparison(user.id);
  }

  @Post('comparisons/items')
  @ApiOperation({ summary: 'Add or replace a car in comparison set' })
  addOrReplaceComparisonCar(
    @CurrentUser() user: AuthenticatedUser,
    @Body() body: AddComparisonCarDto,
  ) {
    return this.service.addOrReplaceComparisonCar(user.id, body);
  }

  @Delete('comparisons/items/:listingId')
  @ApiOperation({ summary: 'Remove a car from comparison set' })
  removeComparisonCar(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.service.removeComparisonCar(user.id, listingId);
  }

  @Get('search-history')
  @ApiOperation({ summary: 'List automotive search history' })
  listSearchHistory(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.service.listSearchHistory(user.id, Number(page) || 1, Number(limit) || 20);
  }

  @Post('search-history')
  @ApiOperation({ summary: 'Record an automotive search with filters' })
  recordSearchHistory(
    @CurrentUser() user: AuthenticatedUser,
    @Body() body: RecordSearchHistoryDto,
  ) {
    return this.service.recordSearchHistory(user.id, body);
  }

  @Delete('search-history/:id')
  @ApiOperation({ summary: 'Delete a single search history entry' })
  deleteSearchHistoryItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.deleteSearchHistoryItem(user.id, id);
  }

  @Delete('search-history')
  @ApiOperation({ summary: 'Clear all automotive search history' })
  clearSearchHistory(@CurrentUser() user: AuthenticatedUser) {
    return this.service.clearSearchHistory(user.id);
  }

  @Get('view-history')
  @ApiOperation({ summary: 'List recently viewed automotive listings' })
  listViewingHistory(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.service.listViewingHistory(user.id, Number(page) || 1, Number(limit) || 20);
  }

  @Delete('view-history/:listingId')
  @ApiOperation({ summary: 'Remove a single item from viewing history' })
  deleteViewingHistoryItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.service.deleteViewingHistoryItem(user.id, listingId);
  }

  @Delete('view-history')
  @ApiOperation({ summary: 'Clear all automotive viewing history' })
  clearViewingHistory(@CurrentUser() user: AuthenticatedUser) {
    return this.service.clearViewingHistory(user.id);
  }

  @Get('conversations')
  @ApiOperation({ summary: 'List automotive conversations from Unified Chat' })
  listConversations(
    @CurrentUser() user: AuthenticatedUser,
    @Query('contextType') contextType?: string,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.service.listAutomotiveConversations(user.id, { contextType, page, limit });
  }
}
