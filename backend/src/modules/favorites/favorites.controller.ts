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
import {
  ApiBearerAuth,
  ApiOperation,
  ApiParam,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { FavoritesService } from './favorites.service';
import { BuyerCollectionsService } from './buyer-collections.service';
import { BuyerComparisonService } from './buyer-comparison.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { AddFavoriteDto } from './dto/add-favorite.dto';
import { GetFavoritesQueryDto } from './dto/get-favorites-query.dto';
import { UpdateInterestStatusDto } from './dto/update-interest-status.dto';
import { UpsertPrivateNoteDto } from './dto/upsert-private-note.dto';
import {
  CollectionItemDto,
  CreateCollectionDto,
  GetCollectionsQueryDto,
  UpdateCollectionDto,
} from './dto/buyer-collection.dto';
import { CompareListingsDto } from './dto/compare-listings.dto';

@ApiTags('Favorites')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller()
export class FavoritesController {
  constructor(
    private readonly favoritesService: FavoritesService,
    private readonly collectionsService: BuyerCollectionsService,
    private readonly comparisonService: BuyerComparisonService,
  ) {}

  // =========================================================================
  // STATIC ROUTES (MUST BE DECLARED BEFORE PARAMETERIZED :listingId ROUTES)
  // =========================================================================

  @Get('favorites')
  @ApiOperation({
    summary: 'Get paginated saved/favorite listings for current user',
    description:
      'Supports pagination, category filtering, Arabic search, interestStatus (incl. UNCLASSIFIED), collectionId, sortBy, and optional unavailable listing inclusion.',
  })
  @ApiResponse({
    status: 200,
    description: 'Paginated favorite listings returned',
  })
  async getMyFavorites(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: GetFavoritesQueryDto,
  ) {
    return this.favoritesService.getMyFavorites(user.id, query);
  }

  @Post('favorites')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Add a listing to favorites via request body' })
  @ApiResponse({ status: 200, description: 'Listing favorited' })
  @ApiResponse({ status: 400, description: 'Listing not published/eligible' })
  @ApiResponse({ status: 404, description: 'Listing not found' })
  async addFavoriteBody(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: AddFavoriteDto,
  ) {
    return this.favoritesService.addFavorite(user.id, dto.listingId);
  }

  @Get('favorites/summary')
  @ApiOperation({
    summary: 'Get Buyer Journey overview KPIs, status counts, and previews',
  })
  async getBuyerSummary(@CurrentUser() user: AuthenticatedUser) {
    return this.favoritesService.getBuyerSummary(user.id);
  }

  @Get('favorites/collections')
  @ApiOperation({ summary: 'List paginated buyer-owned collections' })
  async listCollections(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: GetCollectionsQueryDto,
  ) {
    return this.collectionsService.listCollections(user.id, query);
  }

  @Post('favorites/collections')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a buyer collection' })
  @ApiResponse({ status: 201, description: 'Collection created' })
  @ApiResponse({ status: 409, description: 'Duplicate normalized collection name' })
  async createCollection(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateCollectionDto,
  ) {
    return this.collectionsService.createCollection(user.id, dto);
  }

  @Get('favorites/collections/:collectionId')
  @ApiOperation({ summary: 'Get buyer collection details and listings' })
  @ApiParam({ name: 'collectionId', format: 'uuid' })
  async getCollectionDetails(
    @CurrentUser() user: AuthenticatedUser,
    @Param('collectionId', new ParseUUIDPipe()) collectionId: string,
    @Query() query: GetCollectionsQueryDto,
  ) {
    return this.collectionsService.getCollectionDetails(
      user.id,
      collectionId,
      query,
    );
  }

  @Patch('favorites/collections/:collectionId')
  @ApiOperation({ summary: 'Rename or update a buyer collection' })
  @ApiParam({ name: 'collectionId', format: 'uuid' })
  async updateCollection(
    @CurrentUser() user: AuthenticatedUser,
    @Param('collectionId', new ParseUUIDPipe()) collectionId: string,
    @Body() dto: UpdateCollectionDto,
  ) {
    return this.collectionsService.updateCollection(user.id, collectionId, dto);
  }

  @Delete('favorites/collections/:collectionId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete a buyer collection' })
  @ApiParam({ name: 'collectionId', format: 'uuid' })
  async deleteCollection(
    @CurrentUser() user: AuthenticatedUser,
    @Param('collectionId', new ParseUUIDPipe()) collectionId: string,
  ) {
    return this.collectionsService.deleteCollection(user.id, collectionId);
  }

  @Post('favorites/collections/:collectionId/items')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Add a listing to a buyer collection' })
  @ApiParam({ name: 'collectionId', format: 'uuid' })
  async addCollectionItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('collectionId', new ParseUUIDPipe()) collectionId: string,
    @Body() dto: CollectionItemDto,
  ) {
    return this.collectionsService.addListingToCollection(
      user.id,
      collectionId,
      dto.listingId,
    );
  }

  @Delete('favorites/collections/:collectionId/items/:listingId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Remove a listing from a buyer collection' })
  @ApiParam({ name: 'collectionId', format: 'uuid' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  async removeCollectionItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('collectionId', new ParseUUIDPipe()) collectionId: string,
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
  ) {
    return this.collectionsService.removeListingFromCollection(
      user.id,
      collectionId,
      listingId,
    );
  }

  @Post('favorites/compare')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Compare 2-4 live listings side-by-side with category attributes',
  })
  async compareListings(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CompareListingsDto,
  ) {
    return this.comparisonService.compareListings(user.id, dto.listingIds);
  }

  // =========================================================================
  // PARAMETERIZED :listingId ROUTES (EXISTING CONTRACTS PRESERVED)
  // =========================================================================

  @Post('favorites/:listingId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Add listing to favorites by path parameter' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Listing favorited' })
  async addFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
  ) {
    return this.favoritesService.addFavorite(user.id, listingId);
  }

  @Get('favorites/:listingId/status')
  @ApiOperation({ summary: 'Check whether a listing is favorited by the user' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Favorite status returned' })
  async getFavoriteStatus(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
  ) {
    return this.favoritesService.getFavoriteStatus(user.id, listingId);
  }

  @Patch('favorites/:listingId/interest')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Update or reset (null = UNCLASSIFIED) buyer interest status',
  })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  async updateInterestStatus(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
    @Body() dto: UpdateInterestStatusDto,
  ) {
    return this.favoritesService.updateInterestStatus(
      user.id,
      listingId,
      dto.interestStatus,
    );
  }

  @Get('favorites/:listingId/note')
  @ApiOperation({ summary: 'Read buyer private note for a listing (owner-only)' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  async getPrivateNote(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
  ) {
    return this.favoritesService.getPrivateNote(user.id, listingId);
  }

  @Patch('favorites/:listingId/note')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Create, update, or clear (null/empty) buyer private note',
  })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  async upsertPrivateNote(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
    @Body() dto: UpsertPrivateNoteDto,
  ) {
    return this.favoritesService.upsertPrivateNote(user.id, listingId, dto.note);
  }

  @Delete('favorites/:listingId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Remove listing from favorites' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Listing unfavorited' })
  async removeFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
  ) {
    return this.favoritesService.removeFavorite(user.id, listingId);
  }

  // Mobile Aliases for complete Flutter compatibility
  @Get('listings/favorites')
  @ApiOperation({ summary: 'Alias: Get current user saved listings' })
  async getMyFavoritesAlias(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: GetFavoritesQueryDto,
  ) {
    return this.favoritesService.getMyFavorites(user.id, query);
  }

  @Post('listings/:listingId/favorite')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Alias: Toggle favorite status for listing' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  async toggleFavoriteAlias(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
  ) {
    return this.favoritesService.toggleFavorite(user.id, listingId);
  }
}
