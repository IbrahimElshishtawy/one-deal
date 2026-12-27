import {
  Body,
  Controller,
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
import { AutomotiveOpsService } from './automotive-ops.service';

@ApiTags('Automotive, Featured Services & Section Config')
@Controller()
export class AutomotiveOpsController {
  constructor(private readonly service: AutomotiveOpsService) {}

  @Get('automotive/emergency-types')
  @ApiOperation({ summary: 'List active roadside emergency service types' })
  listEmergencyTypes() {
    return this.service.listEmergencyTypes(true);
  }

  @Post('automotive/emergency-requests')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a roadside emergency request with idempotency support' })
  createEmergencyRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Body() body: {
      serviceTypeSlug?: string;
      serviceTypeId?: string;
      latitude: number;
      longitude: number;
      locationAccuracy?: number;
      locationAddress?: string;
      vehicleInfo?: Record<string, unknown>;
      problemType: string;
      notes?: string;
      contactPhone?: string;
      contactName?: string;
      idempotencyKey?: string;
    },
  ) {
    return this.service.createEmergencyRequest(user.id, body);
  }

  @Get('automotive/emergency-requests/my')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'List current user roadside emergency requests' })
  listMyEmergencyRequests(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listUserEmergencyRequests(
      user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Get('automotive/emergency-requests/:id')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Get owned roadside emergency request details' })
  getMyEmergencyRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getUserEmergencyRequest(user.id, id);
  }

  @Patch('automotive/emergency-requests/:id/cancel')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Cancel owned roadside emergency request' })
  cancelMyEmergencyRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.cancelUserEmergencyRequest(user.id, id);
  }

  @Get('automotive/categories')
  @ApiOperation({ summary: 'List dynamic automotive categories from backend taxonomy' })
  listAutomotiveCategories() {
    return this.service.listAutomotiveCategories();
  }

  @Get('automotive/maintenance-centers')
  @ApiOperation({ summary: 'Discover automotive maintenance centers and services' })
  listMaintenanceCenters(
    @Query('search') search?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('featuredOnly') featuredOnly?: string,
  ) {
    return this.service.listMaintenanceCenters({
      search,
      page: page ? Number(page) : 1,
      limit: limit ? Number(limit) : 20,
      featuredOnly: featuredOnly === 'true',
    });
  }

  @Get('automotive/maintenance-centers/:accountId')
  @ApiOperation({ summary: 'Get maintenance center details and services' })
  getMaintenanceCenterDetail(@Param('accountId', ParseUUIDPipe) accountId: string) {
    return this.service.getMaintenanceCenterDetail(accountId);
  }

  @Get('services/featured')
  @ApiOperation({ summary: 'List active curated featured services (separate from organic most requested)' })
  listFeaturedServices(@Query('sectionSlug') sectionSlug?: string) {
    return this.service.listActiveFeaturedServices(sectionSlug ?? 'services');
  }

  @Get('sections/:sectionSlug/detail-config')
  @ApiOperation({ summary: 'Get dynamic listing details configuration for a marketplace section' })
  getSectionDetailConfig(@Param('sectionSlug') sectionSlug: string) {
    return this.service.getSectionDetailConfig(sectionSlug);
  }
}
