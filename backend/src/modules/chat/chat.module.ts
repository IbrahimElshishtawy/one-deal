import { Module } from '@nestjs/common';
import { ChatController } from './chat.controller';
import { ChatService } from './chat.service';
import { ChatTransactionConversionService } from './chat-transaction-conversion.service';
import { AuthModule } from '../auth/auth.module';
import { WorkflowsModule } from '../workflows/workflows.module';

@Module({
  imports: [AuthModule, WorkflowsModule],
  controllers: [ChatController],
  providers: [ChatService, ChatTransactionConversionService],
  exports: [ChatService, ChatTransactionConversionService],
})
export class ChatModule {}
