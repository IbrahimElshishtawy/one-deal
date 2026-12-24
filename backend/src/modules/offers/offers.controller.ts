import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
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
  CreateOfferDto,
  ListOffersQueryDto,
  RejectOfferDto,
} from './dto/offer.dto';
import { OffersService } from './offers.service';

@ApiTags('Offers & Counter-Offers')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller()
export class OffersController {
  constructor(private readonly service: OffersService) {}

  @Post('seller/buyer-requests/:id/offers')
  @UseGuards(SellerAuthorizationGuard, RateLimitGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @RateLimit(20, 60)
  @HttpCode(HttpStatus.CREATED)
  submitOffer(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) buyerRequestId: string,
    @Body() dto: CreateOfferDto,
    @Headers('idempotency-key') idempotencyKey?: string,
    @Headers('x-account-id') accountId?: string,
  ) {
    return this.service.submitSellerOffer(
      user.id,
      buyerRequestId,
      dto,
      idempotencyKey,
      accountId,
    );
  }

  @Get('buyer-requests/:id/offers')
  listForRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) buyerRequestId: string,
    @Query() query: ListOffersQueryDto,
  ) {
    return this.service.listOffersForRequest(user.id, buyerRequestId, query);
  }

  @Get('offers/:id')
  getOffer(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getOfferById(user.id, id);
  }

  @Post('offers/:id/counter')
  @UseGuards(RateLimitGuard)
  @RateLimit(30, 60)
  @HttpCode(HttpStatus.CREATED)
  counter(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateOfferDto,
    @Headers('idempotency-key') idempotencyKey?: string,
  ) {
    return this.service.counterOffer(user.id, id, dto, idempotencyKey);
  }

  @Post('offers/:id/accept')
  @HttpCode(HttpStatus.OK)
  accept(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.acceptOffer(user.id, id);
  }

  @Post('offers/:id/reject')
  @HttpCode(HttpStatus.OK)
  reject(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: RejectOfferDto,
  ) {
    return this.service.rejectOffer(user.id, id, dto);
  }

  @Post('offers/:id/withdraw')
  @HttpCode(HttpStatus.OK)
  withdraw(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.withdrawOffer(user.id, id);
  }
}
