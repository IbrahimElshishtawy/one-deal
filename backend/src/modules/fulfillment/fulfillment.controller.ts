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
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CreateFulfillmentDto,
  CreateShipmentDto,
  UpdateShipmentStatusDto,
} from './dto/fulfillment.dto';
import { FulfillmentService } from './fulfillment.service';

@ApiTags('Transaction Fulfillment & Shipping')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller()
export class FulfillmentController {
  constructor(private readonly service: FulfillmentService) {}

  @Post('transactions/:id/fulfillments')
  @HttpCode(HttpStatus.CREATED)
  createFulfillment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
    @Body() dto: CreateFulfillmentDto,
  ) {
    return this.service.createFulfillment(user.id, transactionId, dto);
  }

  @Get('transactions/:id/fulfillments')
  listFulfillments(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
  ) {
    return this.service.listFulfillments(user.id, transactionId);
  }

  @Post('fulfillments/:id/shipments')
  @HttpCode(HttpStatus.CREATED)
  createShipment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) fulfillmentId: string,
    @Body() dto: CreateShipmentDto,
  ) {
    return this.service.createShipment(user.id, fulfillmentId, dto);
  }

  @Patch('shipments/:id/status')
  @HttpCode(HttpStatus.OK)
  updateShipmentStatus(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) shipmentId: string,
    @Body() dto: UpdateShipmentStatusDto,
  ) {
    return this.service.updateShipmentStatus(user.id, shipmentId, dto);
  }

  @Get('shipments/:id/tracking')
  getTracking(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) shipmentId: string,
  ) {
    return this.service.getTracking(user.id, shipmentId);
  }

  @Post('fulfillments/:id/confirm-delivery')
  @HttpCode(HttpStatus.OK)
  confirmDelivery(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) fulfillmentId: string,
  ) {
    return this.service.confirmDelivery(user.id, fulfillmentId);
  }
}
