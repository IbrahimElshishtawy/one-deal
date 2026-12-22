import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { OrderPaymentStatus, OrderStatus } from '@prisma/client';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { OrdersService } from './orders.service';
import {
  AdminCancelOrderDto,
  AdminHoldOrderDto,
  AdminRefundPaymentDto,
  ConfirmCodCollectionDto,
  DecideCancellationRequestDto,
  ReviewTransferPaymentDto,
} from './dto/orders.dto';

@Controller('admin/orders')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminOrdersController {
  constructor(private readonly ordersService: OrdersService) {}

  @Get()
  @Permissions('orders.read')
  listOrders(
    @Query('status') status?: OrderStatus,
    @Query('paymentStatus') paymentStatus?: OrderPaymentStatus,
    @Query('categorySlug') categorySlug?: string,
    @Query('section') section?: string,
    @Query('q') q?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.ordersService.listAdminOrders({
      status,
      paymentStatus,
      categorySlug: categorySlug ?? section,
      q,
      page: page ? Number(page) : 1,
      limit: limit ? Number(limit) : 20,
    });
  }

  @Get(':id')
  @Permissions('orders.read')
  getOrder(@Param('id', ParseUUIDPipe) id: string) {
    return this.ordersService.getAdminOrderById(id);
  }

  @Post(':id/hold')
  @Permissions('orders.hold')
  holdOrder(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminHoldOrderDto,
  ) {
    return this.ordersService.holdOrderByAdmin(staff.staffId!, id, dto);
  }

  @Post(':id/cancel')
  @Permissions('orders.cancel')
  cancelOrder(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminCancelOrderDto,
  ) {
    return this.ordersService.cancelOrderByAdmin(staff.staffId!, id, dto);
  }

  @Post(':id/payment/review')
  @Permissions('payments.review')
  reviewPayment(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ReviewTransferPaymentDto,
  ) {
    return this.ordersService.reviewPaymentByAdmin(staff.staffId!, id, dto);
  }

  @Post(':id/payment/refund')
  @Permissions('payments.refund')
  refundPayment(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminRefundPaymentDto,
  ) {
    return this.ordersService.refundPaymentByAdmin(staff.staffId!, id, dto);
  }

  @Post(':id/payment/cod-collect')
  @Permissions('payments.review')
  confirmCodCollection(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ConfirmCodCollectionDto,
  ) {
    return this.ordersService.confirmCodCollectionByAdmin(
      staff.staffId!,
      id,
      dto,
    );
  }

  @Post(':id/cancellations/:requestId/decision')
  @Permissions('orders.cancel')
  decideCancellation(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Param('requestId', ParseUUIDPipe) requestId: string,
    @Body() dto: DecideCancellationRequestDto,
  ) {
    return this.ordersService.decideCancellationRequestByAdmin(
      staff.staffId!,
      id,
      requestId,
      dto,
    );
  }
}
