import {
  Body,
  Controller,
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
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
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
  CancelBuyerRequestDto,
  CreateBuyerRequestDto,
  ListBuyerRequestsQueryDto,
  UpdateBuyerRequestDto,
} from './dto/buyer-request.dto';
import { BuyerRequestsService } from './buyer-requests.service';

@ApiTags('Buyer Requests')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller()
export class BuyerRequestsController {
  constructor(private readonly service: BuyerRequestsService) {}

  @Post('buyer-requests')
  @UseGuards(RateLimitGuard)
  @RateLimit(10, 60)
  @HttpCode(HttpStatus.CREATED)
  create(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateBuyerRequestDto,
    @Headers('idempotency-key') idempotencyKey?: string,
  ) {
    return this.service.create(user.id, dto, idempotencyKey);
  }

  @Get('buyer-requests/mine')
  listMine(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListBuyerRequestsQueryDto,
  ) {
    return this.service.listMine(user.id, query);
  }

  @Get('buyer-requests/:id')
  getById(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getByIdForBuyer(user.id, id);
  }

  @Patch('buyer-requests/:id')
  update(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateBuyerRequestDto,
  ) {
    return this.service.update(user.id, id, dto);
  }

  @Post('buyer-requests/:id/close')
  @HttpCode(HttpStatus.OK)
  close(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.close(user.id, id);
  }

  @Post('buyer-requests/:id/cancel')
  @HttpCode(HttpStatus.OK)
  cancel(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CancelBuyerRequestDto,
  ) {
    return this.service.cancel(user.id, id, dto);
  }

  @Get('seller/buyer-requests')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  listForSeller(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListBuyerRequestsQueryDto,
    @Headers('x-account-id') accountId?: string,
  ) {
    return this.service.listForSeller(user.id, query, accountId);
  }

  @Get('seller/buyer-requests/:id')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  getByIdForSeller(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Headers('x-account-id') accountId?: string,
  ) {
    return this.service.getByIdForSeller(user.id, id, accountId);
  }
}
