import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiParam,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { SupportService } from './support.service';
import { CreateSupportTicketDto } from './dto/create-support-ticket.dto';
import { GetSupportTicketsQueryDto } from './dto/get-support-tickets-query.dto';

@ApiTags('Support & Help Center')
@Controller('support')
export class SupportController {
  constructor(private readonly supportService: SupportService) {}

  @Get('faq')
  @ApiOperation({ summary: 'Get published FAQ items for the Help Center' })
  @ApiResponse({ status: 200, description: 'FAQ list returned' })
  async getFaq() {
    return this.supportService.getFaq();
  }

  @Get('tickets')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'List support tickets owned by authenticated user' })
  @ApiResponse({ status: 200, description: 'Paginated support tickets returned' })
  @ApiResponse({ status: 401, description: 'Unauthorized' })
  async getTickets(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: GetSupportTicketsQueryDto,
  ) {
    return this.supportService.getTickets(user.id, query);
  }

  @Get('tickets/:id')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Get a single support ticket owned by authenticated user' })
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Support ticket returned' })
  @ApiResponse({ status: 403, description: 'Forbidden' })
  @ApiResponse({ status: 404, description: 'Ticket not found' })
  async getTicketById(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', new ParseUUIDPipe()) id: string,
  ) {
    return this.supportService.getTicketById(user.id, id);
  }

  @Post('tickets')
  @UseGuards(JwtAuthGuard, RateLimitGuard)
  @RateLimit(10, 300)
  @ApiBearerAuth('BearerAuth')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a new support ticket, complaint, or issue report' })
  @ApiResponse({ status: 201, description: 'Support ticket created' })
  @ApiResponse({ status: 400, description: 'Validation error' })
  @ApiResponse({ status: 401, description: 'Unauthorized' })
  async createTicket(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateSupportTicketDto,
  ) {
    return this.supportService.createTicket(user.id, dto);
  }
}
