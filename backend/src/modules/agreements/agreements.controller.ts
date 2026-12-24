import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Ip,
  Param,
  ParseUUIDPipe,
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
  AcceptAgreementDto,
  CreateAgreementDto,
  ReviseAgreementDto,
} from './dto/agreement.dto';
import { AgreementsService } from './agreements.service';

@ApiTags('Transaction Agreements')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('transactions/:id/agreement')
export class AgreementsController {
  constructor(private readonly service: AgreementsService) {}

  @Post()
  @HttpCode(HttpStatus.CREATED)
  create(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
    @Body() dto: CreateAgreementDto,
  ) {
    return this.service.createFromTransaction(user.id, transactionId, dto);
  }

  @Get()
  get(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
  ) {
    return this.service.getAgreement(user.id, transactionId);
  }

  @Post('revise')
  @HttpCode(HttpStatus.CREATED)
  revise(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
    @Body() dto: ReviseAgreementDto,
  ) {
    return this.service.reviseAgreement(user.id, transactionId, dto);
  }

  @Post('accept')
  @HttpCode(HttpStatus.OK)
  accept(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
    @Body() dto: AcceptAgreementDto,
    @Ip() ip?: string,
  ) {
    return this.service.acceptAgreement(user.id, transactionId, dto, ip);
  }

  @Get('history')
  history(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) transactionId: string,
  ) {
    return this.service.getHistory(user.id, transactionId);
  }
}
