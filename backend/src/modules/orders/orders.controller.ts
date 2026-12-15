import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { OrdersService } from './orders.service';
import { ShippingQuoteService } from './shipping-quote.service';
import {
  AddShipmentEventDto,
  CalculateShippingQuoteDto,
  CreateCheckoutDto,
  DecideCancellationRequestDto,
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
  listMyOrders(@Req() req: any) {
    return this.ordersService.listBuyerOrders(req.user.userId);
  }

  @Get('seller/incoming')
  listSellerIncomingOrders(@Req() req: any) {
    return this.ordersService.listSellerIncomingOrders(req.user.userId);
  }

  @Get(':id')
  getMyOrder(@Req() req: any, @Param('id', ParseUUIDPipe) id: string) {
    return this.ordersService.getBuyerOrderById(req.user.userId, id);
  }

  @Post(':id/payment/transfer-proof')
  submitTransferProof(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: SubmitTransferProofDto,
  ) {
    return this.ordersService.submitTransferProof(req.user.userId, id, dto);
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
  transitionBySeller(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: TransitionOrderStatusDto,
  ) {
    return this.ordersService.transitionOrderBySeller(req.user.userId, id, dto);
  }

  @Post(':id/seller/payment/review')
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
