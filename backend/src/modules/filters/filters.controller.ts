import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { FiltersService } from './filters.service';
import { CreateSavedSearchDto } from './dto/filter-admin.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';

@ApiTags('Filters')
@Controller('filters')
export class FiltersController {
  constructor(private readonly filtersService: FiltersService) {}

  @Get('config')
  @ApiOperation({
    summary: 'Get published category-specific filter definitions, groups, options, conditions & sort options',
  })
  async getPublishedConfig(
    @Query('categoryId') categoryId?: string,
    @Query('categorySlug') categorySlug?: string,
    @Query('subcategoryId') subcategoryId?: string,
    @Query('subcategorySlug') subcategorySlug?: string,
  ) {
    return this.filtersService.getPublishedFilterConfig({
      categoryId,
      categorySlug,
      subcategoryId,
      subcategorySlug,
    });
  }

  @Get('saved-searches')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({ summary: 'List current user saved searches' })
  async listSavedSearches(@CurrentUser() user: AuthenticatedUser) {
    return this.filtersService.listSavedSearches(user.id);
  }

  @Post('saved-searches')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Save current search & filter criteria' })
  async createSavedSearch(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateSavedSearchDto,
  ) {
    return this.filtersService.createSavedSearch(user.id, dto);
  }

  @Delete('saved-searches/:id')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({ summary: 'Delete a saved search belonging to the current user' })
  async deleteSavedSearch(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.filtersService.deleteSavedSearch(user.id, id);
  }
}
