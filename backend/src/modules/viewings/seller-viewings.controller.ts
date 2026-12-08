import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { SellerCapability } from '../../core/enums/domain.enums';
import { RequireSellerCapability } from '../accounts/decorators/require-seller-capability.decorator';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { GetViewingsQueryDto } from './dto/get-viewings-query.dto';
import { ViewingsService } from './viewings.service';

@ApiTags('Live Property Viewings — Seller Center')
@ApiBearerAuth('BearerAuth')
@Controller('seller/viewings')
export class SellerViewingsController {
  constructor(private readonly viewingsService: ViewingsService) {}

  @Get()
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @ApiOperation({ summary: 'List viewings managed by the authenticated verified seller' })
  @ApiResponse({ status: 200, description: 'Seller viewings and summary returned' })
  async getSellerViewings(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: GetViewingsQueryDto,
  ) {
    return this.viewingsService.getSellerViewings(user.id, query);
  }
}
