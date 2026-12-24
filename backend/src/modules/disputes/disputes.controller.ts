import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AddDisputeEvidenceDto,
  AddDisputeMessageDto,
  AssignDisputeDto,
  OpenDisputeDto,
  ResolveDisputeDto,
} from './dto/dispute.dto';
import { DisputesService } from './disputes.service';

@ApiTags('Transaction Disputes')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller()
export class DisputesController {
  constructor(private readonly service: DisputesService) {}

  @Post('transactions/:id/disputes')
  @HttpCode(HttpStatus.CREATED)
  openDispute(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
    @Body() dto: OpenDisputeDto,
  ) {
    return this.service.openDispute(user.id, transactionId, dto);
  }

  @Get('transactions/:id/disputes')
  listForTransaction(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
  ) {
    return this.service.listForTransaction(user.id, transactionId);
  }

  @Get('disputes/:id')
  getById(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) disputeId: string,
  ) {
    return this.service.getById(user.id, disputeId);
  }

  @Post('disputes/:id/evidence')
  @HttpCode(HttpStatus.CREATED)
  addEvidence(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) disputeId: string,
    @Body() dto: AddDisputeEvidenceDto,
  ) {
    return this.service.addEvidence(user.id, disputeId, dto);
  }

  @Post('disputes/:id/messages')
  @HttpCode(HttpStatus.CREATED)
  addMessage(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) disputeId: string,
    @Body() dto: AddDisputeMessageDto,
  ) {
    return this.service.addMessage(user.id, disputeId, dto);
  }
}

@ApiTags('Admin Transaction Disputes')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/disputes')
export class AdminDisputesController {
  constructor(private readonly service: DisputesService) {}

  @Post(':id/assign')
  @Permissions('transactions.dispute.manage')
  @HttpCode(HttpStatus.OK)
  assign(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) disputeId: string,
    @Body() dto: AssignDisputeDto,
  ) {
    if (!staff?.staffId) throw new ForbiddenException('Staff identity required');
    return this.service.assignAdmin(staff.staffId, disputeId, dto);
  }

  @Post(':id/resolve')
  @Permissions('transactions.dispute.manage')
  @HttpCode(HttpStatus.OK)
  resolve(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) disputeId: string,
    @Body() dto: ResolveDisputeDto,
  ) {
    if (!staff?.staffId) throw new ForbiddenException('Staff identity required');
    return this.service.resolveAdmin(staff.staffId, disputeId, dto);
  }
}
