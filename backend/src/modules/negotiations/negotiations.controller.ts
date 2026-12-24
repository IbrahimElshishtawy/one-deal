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
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  ListNegotiationMessagesQueryDto,
  SendNegotiationMessageDto,
} from './dto/negotiation.dto';
import { NegotiationsService } from './negotiations.service';

@ApiTags('Negotiations')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('negotiations')
export class NegotiationsController {
  constructor(private readonly service: NegotiationsService) {}

  @Get(':id')
  getThread(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getThread(user.id, id);
  }

  @Get(':id/messages')
  listMessages(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Query() query: ListNegotiationMessagesQueryDto,
  ) {
    return this.service.listMessages(user.id, id, query);
  }

  @Post(':id/messages')
  @UseGuards(RateLimitGuard)
  @RateLimit(60, 60)
  @HttpCode(HttpStatus.CREATED)
  sendMessage(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: SendNegotiationMessageDto,
    @Headers('idempotency-key') idempotencyKey?: string,
  ) {
    return this.service.sendMessage(user.id, id, dto, idempotencyKey);
  }
}
