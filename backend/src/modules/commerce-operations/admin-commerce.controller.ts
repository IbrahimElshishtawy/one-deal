import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import {
  AdminCommerceActionDto,
  ListCommerceTransactionsQueryDto,
} from './dto/commerce-operations.dto';
import { CommerceOperationsService } from './commerce-operations.service';

@Controller('admin/commerce')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminCommerceController {
  constructor(private readonly service: CommerceOperationsService) {}

  @Get('overview')
  @Permissions('orders.read')
  getOverview() {
    return this.service.getLiveOverview();
  }

  @Get('transactions')
  @Permissions('orders.read')
  listTransactions(@Query() query: ListCommerceTransactionsQueryDto) {
    return this.service.listTransactions(query);
  }

  @Get('transactions/:id')
  @Permissions('orders.read')
  getTransactionDetails(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.getTransactionDetails(id);
  }

  @Post('transactions/:id/actions')
  @Permissions('orders.hold')
  performAction(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminCommerceActionDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.service.performAdminAction(staff.staffId, id, dto, requestId);
  }
}
