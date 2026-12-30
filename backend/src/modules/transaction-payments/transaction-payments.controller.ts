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
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CreatePaymentIntentDto,
  RequestRefundDto,
  TransactionPaymentWebhookPayload,
} from './dto/transaction-payment.dto';
import { TransactionPaymentsService } from './transaction-payments.service';

@ApiTags('Transaction Payments')
@Controller()
export class TransactionPaymentsController {
  constructor(private readonly service: TransactionPaymentsService) {}

  @Post('transactions/:id/payment-intents')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.CREATED)
  createIntent(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
    @Body() dto: CreatePaymentIntentDto,
    @Headers('idempotency-key') idempotencyKey?: string,
  ) {
    return this.service.createPaymentIntent(
      user.id,
      transactionId,
      dto,
      idempotencyKey,
    );
  }

  @Get('transactions/:id/payments')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  listPayments(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
  ) {
    return this.service.listPayments(user.id, transactionId);
  }

  @Get('transactions/:id/payments/:paymentId')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  getPayment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
    @Param('paymentId', ParseUUIDPipe) paymentId: string,
  ) {
    return this.service.getPaymentById(user.id, transactionId, paymentId);
  }

  @Post('payments/:paymentId/cancel')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  cancelIntent(
    @CurrentUser() user: AuthenticatedUser,
    @Param('paymentId', ParseUUIDPipe) paymentId: string,
  ) {
    return this.service.cancelPaymentIntent(user.id, paymentId);
  }

  @Post('payments/:paymentId/refunds')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.CREATED)
  requestRefund(
    @CurrentUser() user: AuthenticatedUser,
    @Param('paymentId', ParseUUIDPipe) paymentId: string,
    @Body() dto: RequestRefundDto,
    @Headers('idempotency-key') idempotencyKey?: string,
  ) {
    return this.service.requestRefund(user.id, paymentId, dto, idempotencyKey);
  }

  @Post('payments/webhooks/:provider')
  @HttpCode(HttpStatus.OK)
  handleWebhook(
    @Param('provider') provider: string,
    @Body() payload: TransactionPaymentWebhookPayload,
    @Query('hmac') queryHmac?: string,
    @Headers('x-paymob-hmac') paymobHmac?: string,
    @Headers('x-payment-signature') signature?: string,
  ) {
    const rawPayload = JSON.stringify(payload);
    return this.service.processWebhook(
      provider,
      payload,
      rawPayload,
      signature ?? queryHmac ?? paymobHmac,
    );
  }
}
