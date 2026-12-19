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
import { SellerCapability } from '../../core/enums/domain.enums';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { RequireSellerCapability } from '../accounts/decorators/require-seller-capability.decorator';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CancelPurchaseRequestDto,
  CreatePurchaseRequestDto,
  RespondPurchaseRequestDto,
  SellerPurchaseRequestsQueryDto,
} from './dto/purchase-requests.dto';
import { PurchaseRequestsService } from './purchase-requests.service';

@ApiTags('Purchase Requests')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('purchase-requests')
export class PurchaseRequestsController {
  constructor(private readonly service: PurchaseRequestsService) {}

  @Post()
  @UseGuards(RateLimitGuard)
  @RateLimit(20, 60)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary:
      'Submit an atomic purchase/reservation request for a listing (concurrency-safe)',
  })
  async create(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreatePurchaseRequestDto,
  ) {
    return this.service.createRequest(user.id, dto);
  }

  @Get('my')
  @ApiOperation({ summary: 'List purchase requests submitted by current buyer' })
  async listMyRequests(@CurrentUser() user: AuthenticatedUser) {
    return this.service.listBuyerRequests(user.id);
  }

  @Get('seller')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @ApiOperation({ summary: 'List purchase requests received by seller account' })
  async listSellerRequests(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerPurchaseRequestsQueryDto,
  ) {
    return this.service.listSellerRequests(user.id, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a single purchase request (buyer or seller only)' })
  async getById(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.service.getRequestById(id, user.id);
  }

  @Patch(':id/respond')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Seller confirms, completes, or rejects a purchase request',
  })
  async respond(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: RespondPurchaseRequestDto,
  ) {
    return this.service.respondToRequest(id, user.id, dto);
  }

  @Patch(':id/cancel')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Buyer cancels an active purchase request' })
  async cancel(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CancelPurchaseRequestDto,
  ) {
    return this.service.cancelRequest(id, user.id, dto);
  }
}
