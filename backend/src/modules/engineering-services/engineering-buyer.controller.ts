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
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CreateEngineeringLocationDto,
  ListEngineeringLocationsQueryDto,
  UpdateEngineeringLocationDto,
} from './dto/engineering-location.dto';
import { ListEngineeringFavoritesQueryDto } from './dto/engineering-favorites.dto';
import { EngineeringFavoritesService } from './engineering-favorites.service';
import { EngineeringLocationsService } from './engineering-locations.service';

@ApiTags('Engineering Services Buyer')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('engineering-services')
export class EngineeringBuyerController {
  constructor(
    private readonly locationsService: EngineeringLocationsService,
    private readonly favoritesService: EngineeringFavoritesService,
  ) {}

  // =========================================================================
  // SAVED ENGINEERING LOCATIONS
  // =========================================================================

  @Get('locations')
  @ApiOperation({ summary: 'List current user saved engineering locations' })
  @ApiResponse({ status: 200, description: 'Paginated saved locations' })
  listLocations(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListEngineeringLocationsQueryDto,
  ) {
    return this.locationsService.listMyLocations(user.id, query);
  }

  @Post('locations')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a new saved engineering location' })
  @ApiResponse({ status: 201, description: 'Saved location created' })
  createLocation(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateEngineeringLocationDto,
  ) {
    return this.locationsService.createLocation(user.id, dto);
  }

  @Patch('locations/:id')
  @ApiOperation({ summary: 'Update a saved engineering location' })
  @ApiParam({ name: 'id', format: 'uuid' })
  updateLocation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateEngineeringLocationDto,
  ) {
    return this.locationsService.updateLocation(user.id, id, dto);
  }

  @Post('locations/:id/set-default')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Set a saved engineering location as default' })
  @ApiParam({ name: 'id', format: 'uuid' })
  setDefaultLocation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.locationsService.setDefaultLocation(user.id, id);
  }

  @Delete('locations/:id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete a saved engineering location' })
  @ApiParam({ name: 'id', format: 'uuid' })
  deleteLocation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.locationsService.deleteLocation(user.id, id);
  }

  // =========================================================================
  // SECTION-ISOLATED ENGINEERING FAVORITES (SERVICES / ENGINEERS / OFFICES)
  // =========================================================================

  @Get('favorites')
  @ApiOperation({
    summary:
      'List section-isolated engineering favorites (services, engineers, offices)',
  })
  listFavorites(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListEngineeringFavoritesQueryDto,
  ) {
    return this.favoritesService.listFavorites(user.id, query);
  }

  @Post('favorites/services/:listingId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Favorite an engineering service listing' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  addServiceFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.favoritesService.addServiceFavorite(user.id, listingId);
  }

  @Delete('favorites/services/:listingId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Remove an engineering service from favorites' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  removeServiceFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.favoritesService.removeServiceFavorite(user.id, listingId);
  }

  @Post('favorites/providers/:accountId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Favorite an approved engineering provider (engineer or office)',
  })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  addProviderFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('accountId', ParseUUIDPipe) accountId: string,
  ) {
    return this.favoritesService.addProviderFavorite(user.id, accountId);
  }

  @Delete('favorites/providers/:accountId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Remove an engineering provider from favorites' })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  removeProviderFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('accountId', ParseUUIDPipe) accountId: string,
  ) {
    return this.favoritesService.removeProviderFavorite(user.id, accountId);
  }
}
