import {
  Controller,
  Get,
  Post,
  Param,
  ParseUUIDPipe,
  Query,
  Body,
  Headers,
  UseGuards,
  HttpCode,
  HttpStatus,
  Sse,
  MessageEvent,
} from '@nestjs/common';
import { Observable } from 'rxjs';
import {
  ApiTags,
  ApiOperation,
  ApiResponse,
  ApiBearerAuth,
} from '@nestjs/swagger';
import { ChatService } from './chat.service';
import {
  ChatTransactionConversionService,
  StartTransactionFromChatDto,
} from './chat-transaction-conversion.service';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { StartConversationDto } from './dto/start-conversation.dto';
import { StartContextualConversationDto } from './dto/start-contextual-conversation.dto';
import { SendMessageDto } from './dto/send-message.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CurrentUser,
  AuthenticatedUser,
} from '../auth/decorators/current-user.decorator';

@ApiTags('Chat & Messages')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('conversations')
export class ChatController {
  constructor(
    private readonly chatService: ChatService,
    private readonly conversionService: ChatTransactionConversionService,
  ) {}

  @Sse('stream')
  @ApiOperation({
    summary: 'Real-time SSE stream for incoming chat messages (Redis Pub/Sub)',
  })
  streamMessages(
    @CurrentUser() user: AuthenticatedUser,
  ): Observable<MessageEvent> {
    return this.chatService.subscribeToUserStream(user.id);
  }

  @Get()
  @ApiOperation({ summary: 'List user active conversations' })
  @ApiResponse({ status: 200, description: 'Conversations returned' })
  async getMyConversations(@CurrentUser() user: AuthenticatedUser) {
    return this.chatService.getUserConversations(user.id);
  }

  @Post()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary: 'Start or get an existing conversation for a listing',
  })
  @ApiResponse({
    status: 201,
    description: 'Conversation started or retrieved',
  })
  async startConversation(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: StartConversationDto,
  ) {
    return this.chatService.getOrCreateConversation(dto.listingId, user.id);
  }

  @Post('contextual')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary:
      'Start or retrieve a General Store or Context-Aware conversation for a Business',
  })
  @ApiResponse({
    status: 201,
    description: 'Contextual or general store conversation started or retrieved',
  })
  async startContextualConversation(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: StartContextualConversationDto,
  ) {
    return this.chatService.getOrCreateContextualConversation(user.id, dto);
  }

  @Get(':id/messages')
  @ApiOperation({ summary: 'Get paginated message history for a conversation' })
  @ApiResponse({ status: 200, description: 'Messages returned' })
  @ApiResponse({ status: 403, description: 'Forbidden (Not a participant)' })
  async getMessages(
    @Param('id', ParseUUIDPipe) conversationId: string,
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page = 1,
    @Query('limit') limit = 30,
  ) {
    return this.chatService.getMessages(
      conversationId,
      user.id,
      Number(page),
      Number(limit),
    );
  }

  @Post(':id/messages')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Send text message inside conversation' })
  @ApiResponse({ status: 201, description: 'Message sent' })
  @ApiResponse({ status: 403, description: 'Forbidden' })
  async sendMessage(
    @Param('id', ParseUUIDPipe) conversationId: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: SendMessageDto,
    @Headers('idempotency-key') idempotencyKeyHeader?: string,
  ) {
    const clientMessageId =
      dto.clientMessageId?.trim() ||
      (typeof idempotencyKeyHeader === 'string' &&
      idempotencyKeyHeader.trim().length > 0
        ? idempotencyKeyHeader.trim().slice(0, 100)
        : undefined);
    return this.chatService.sendMessage(
      conversationId,
      user.id,
      dto.text,
      clientMessageId,
      dto.messageType ?? 'text',
      dto.payload,
    );
  }

  @Post(':id/start-transaction')
  @UseGuards(RateLimitGuard)
  @RateLimit(10, 60)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary: 'Convert an existing conversation into a formal CommerceTransaction',
  })
  async startTransaction(
    @Param('id', ParseUUIDPipe) conversationId: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: StartTransactionFromChatDto,
    @Headers('idempotency-key') idempotencyKeyHeader?: string,
  ) {
    return this.conversionService.startTransactionFromConversation(
      user.id,
      conversationId,
      dto,
      idempotencyKeyHeader,
    );
  }
}
