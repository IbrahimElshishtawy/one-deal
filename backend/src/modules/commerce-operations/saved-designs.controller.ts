import {
  Body,
  Controller,
  Delete,
  Get,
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
import { SavedDesignsService } from './saved-designs.service';
import {
  CreateSavedDesignDto,
  ShowroomsMapQueryDto,
  ToggleShareDesignDto,
  UpdateSavedDesignDto,
} from './dto/saved-designs.dto';

@ApiTags('Home Appliances — Saved Designs & Showrooms Map')
@Controller('home-appliances')
export class SavedDesignsController {
  constructor(private readonly savedDesignsService: SavedDesignsService) {}

  @Get('showrooms/map')
  @ApiOperation({ summary: 'Get verified showrooms & stores with coordinates' })
  getShowroomsMap(@Query() query: ShowroomsMapQueryDto) {
    return this.savedDesignsService.getShowroomsMap(query);
  }

  @Get('saved-designs/shared/:shareToken')
  @ApiOperation({ summary: 'View a publicly shared room design (no PII)' })
  getSharedDesign(@Param('shareToken') shareToken: string) {
    return this.savedDesignsService.getSharedDesign(shareToken);
  }

  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @Get('saved-designs')
  @ApiOperation({ summary: 'List authenticated buyer saved designs' })
  listDesigns(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('roomSlug') roomSlug?: string,
  ) {
    return this.savedDesignsService.listUserDesigns(
      user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
      roomSlug,
    );
  }

  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @Post('saved-designs')
  @ApiOperation({ summary: 'Save a room design with linked products' })
  createDesign(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateSavedDesignDto,
  ) {
    return this.savedDesignsService.createDesign(user.id, dto);
  }

  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @Get('saved-designs/:id')
  @ApiOperation({ summary: 'Get a single saved design with live product status' })
  getDesign(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.savedDesignsService.getDesignById(user.id, id);
  }

  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @Patch('saved-designs/:id')
  @ApiOperation({ summary: 'Update an owned saved design' })
  updateDesign(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateSavedDesignDto,
  ) {
    return this.savedDesignsService.updateDesign(user.id, id, dto);
  }

  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @Delete('saved-designs/:id')
  @ApiOperation({ summary: 'Soft-delete an owned saved design' })
  deleteDesign(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.savedDesignsService.deleteDesign(user.id, id);
  }

  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @Post('saved-designs/:id/duplicate')
  @ApiOperation({ summary: 'Duplicate a saved design into a new copy' })
  duplicateDesign(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.savedDesignsService.duplicateDesign(user.id, id);
  }

  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @Post('saved-designs/:id/share')
  @ApiOperation({ summary: 'Enable or disable public sharing for a design' })
  toggleShare(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ToggleShareDesignDto,
  ) {
    return this.savedDesignsService.toggleShare(user.id, id, dto.isPublic);
  }

  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @Post('saved-designs/:id/add-to-cart')
  @ApiOperation({ summary: 'Add available design products to buyer cart' })
  addToCart(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.savedDesignsService.addDesignItemsToCart(user.id, id);
  }
}
