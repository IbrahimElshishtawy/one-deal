import {
  Body,
  Controller,
  Get,
  Headers,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { OrderStatus } from '@prisma/client';
import { SellerCapability } from '../../core/enums/domain.enums';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RequireSellerCapability } from '../accounts/decorators/require-seller-capability.decorator';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import { OrdersService } from './orders.service';
import { ShippingQuoteService } from './shipping-quote.service';
import {
  AddShipmentEventDto,
  CalculateShippingQuoteDto,
  CreateCheckoutDto,
  DecideCancellationRequestDto,
  InitiateOrderGatewayPaymentDto,
  RequestOrderCancellationDto,
  ReviewTransferPaymentDto,
  SubmitTransferProofDto,
  TransitionOrderStatusDto,
} from './dto/orders.dto';

@Controller('orders')
@UseGuards(JwtAuthGuard)
export class OrdersController {
  constructor(
    private readonly ordersService: OrdersService,
    private readonly shippingQuoteService: ShippingQuoteService,
  ) {}

  @Post('shipping/quote')
  calculateShippingQuote(@Body() dto: CalculateShippingQuoteDto) {
    return this.shippingQuoteService.calculateQuote(dto);
  }

  @Post('checkout')
  createCheckout(@Req() req: any, @Body() dto: CreateCheckoutDto) {
    return this.ordersService.createCheckout(req.user.userId, dto);
  }

  @Get('my')
  listMyOrders(
    @Req() req: any,
    @Query('categorySlug') categorySlug?: string,
    @Query('section') section?: string,
    @Query('status') status?: OrderStatus,
  ) {
    return this.ordersService.listBuyerOrders(req.user.userId, {
      categorySlug: categorySlug ?? section,
      status,
    });
  }

  @Get('my/stats')
  getMyOrderStats(
    @Req() req: any,
    @Query('categorySlug') categorySlug?: string,
    @Query('section') section?: string,
  ) {
    return this.ordersService.getBuyerOrderStats(
      req.user.userId,
      categorySlug ?? section,
    );
  }

  @Get('seller/incoming')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  listSellerIncomingOrders(
    @Req() req: any,
    @Query('categorySlug') categorySlug?: string,
    @Query('section') section?: string,
    @Query('status') status?: OrderStatus,
  ) {
    return this.ordersService.listSellerIncomingOrders(
      req.user.userId,
      categorySlug ?? section,
      status,
    );
  }

  @Get('seller/stats')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  getSellerOrderStats(
    @Req() req: any,
    @Query('categorySlug') categorySlug?: string,
    @Query('section') section?: string,
  ) {
    return this.ordersService.getSellerOrderStats(
      req.user.userId,
      categorySlug ?? section,
    );
  }

  @Get('seller/:id')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  getSellerOrderById(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Query('categorySlug') categorySlug?: string,
    @Query('section') section?: string,
  ) {
    return this.ordersService.getSellerOrderById(
      req.user.userId,
      id,
      categorySlug ?? section,
    );
  }

  @Get(':id')
  getMyOrder(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Query('categorySlug') categorySlug?: string,
    @Query('section') section?: string,
  ) {
    return this.ordersService.getBuyerOrderById(
      req.user.userId,
      id,
      categorySlug ?? section,
    );
  }

  @Post(':id/payment/transfer-proof')
  submitTransferProof(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: SubmitTransferProofDto,
  ) {
    return this.ordersService.submitTransferProof(req.user.userId, id, dto);
  }

  @Post(':id/payment/gateway-intent')
  initiateOnlineGatewayPayment(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: InitiateOrderGatewayPaymentDto,
    @Headers('idempotency-key') idempotencyKey?: string,
  ) {
    return this.ordersService.initiateOnlineGatewayPayment(
      req.user.userId,
      id,
      dto,
      idempotencyKey,
    );
  }

  @Post(':id/cancel')
  requestCancellation(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: RequestOrderCancellationDto,
  ) {
    return this.ordersService.requestCancellationByBuyer(
      req.user.userId,
      id,
      dto,
    );
  }

  @Post(':id/seller/transition')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  transitionBySeller(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: TransitionOrderStatusDto,
  ) {
    return this.ordersService.transitionOrderBySeller(req.user.userId, id, dto);
  }

  @Post(':id/seller/payment/review')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  reviewTransferBySeller(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ReviewTransferPaymentDto,
  ) {
    return this.ordersService.reviewTransferPaymentBySeller(
      req.user.userId,
      id,
      dto,
    );
  }

  @Post(':id/shipment/events')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  addShipmentEvent(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AddShipmentEventDto,
  ) {
    return this.ordersService.addShipmentEventBySeller(
      req.user.userId,
      id,
      dto,
    );
  }

  @Post(':id/cancellations/:requestId/seller/decision')
  @UseGuards(SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  decideCancellationBySeller(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Param('requestId', ParseUUIDPipe) requestId: string,
    @Body() dto: DecideCancellationRequestDto,
  ) {
    return this.ordersService.decideCancellationRequestBySeller(
      req.user.userId,
      id,
      requestId,
      dto,
    );
  }
}
