import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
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
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  AnyPermissions,
  CurrentStaff,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import {
  CreateFinancingRequestDto,
  FinancingRequestsService,
  TransitionFinancingStatusDto,
} from './financing-requests.service';

@ApiTags('Home & Living — Financing Requests (Buyer)')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('marketplace/electronics-decor/financing')
export class BuyerFinancingController {
  constructor(private readonly financingService: FinancingRequestsService) {}

  @Post()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary:
      'Create or submit a Home & Living Financing Request (explicit consent required for submission)',
  })
  createRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateFinancingRequestDto,
  ) {
    return this.financingService.createRequest(user.id, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List authenticated buyer financing requests' })
  listMyRequests(@CurrentUser() user: AuthenticatedUser) {
    return this.financingService.listMyRequests(user.id);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get buyer financing request details & history' })
  getMyRequestById(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.financingService.getMyRequestById(user.id, id);
  }

  @Patch(':id/cancel')
  @ApiOperation({ summary: 'Cancel buyer financing request' })
  cancelMyRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body?: { reason?: string },
  ) {
    return this.financingService.cancelMyRequest(user.id, id, body?.reason);
  }
}

@ApiTags('Admin — Home & Living Financing Workflow')
@Controller('admin/marketplace/electronics-decor/financing')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminFinancingController {
  constructor(private readonly financingService: FinancingRequestsService) {}

  @Get()
  @AnyPermissions('home_living.financing.read', 'home_living.financing.manage')
  listRequests(@Query('status') status?: string) {
    return this.financingService.adminListRequests(status);
  }

  @Patch(':id/status')
  @AnyPermissions('home_living.financing.manage')
  transitionStatus(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: TransitionFinancingStatusDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.financingService.adminTransitionStatus(
      staff.staffId,
      id,
      dto,
      requestId,
    );
  }
}
