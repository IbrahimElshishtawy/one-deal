import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Param,
  ParseUUIDPipe,
  Put,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import {
  ListRealEstateOffersQueryDto,
  UpdateRealEstateOfferPolicyDto,
} from './dto/real-estate-offers.dto';
import { RealEstateOffersService } from './real-estate-offers.service';

@ApiTags('Admin — Real Estate Offers')
@ApiBearerAuth('BearerAuth')
@Controller('admin/real-estate/offers')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminRealEstateOffersController {
  constructor(private readonly service: RealEstateOffersService) {}

  @Get('policy')
  @Permissions('orders.read')
  getPolicy() {
    return this.service.getPolicy();
  }

  @Put('policy')
  @Permissions('orders.hold')
  updatePolicy(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() dto: UpdateRealEstateOfferPolicyDto,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.service.updatePolicy(staff.staffId, dto);
  }

  @Get()
  @Permissions('orders.read')
  listOffers(@Query() query: ListRealEstateOffersQueryDto) {
    return this.service.listAdminOffers(query);
  }

  @Get(':workflowId')
  @Permissions('orders.read')
  getOfferDetail(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('workflowId', ParseUUIDPipe) workflowId: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.service.getOfferDetail(staff.staffId, workflowId, true);
  }
}
