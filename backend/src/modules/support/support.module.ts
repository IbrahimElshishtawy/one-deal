import { Module } from '@nestjs/common';
import { SupportController } from './support.controller';
import { LegalController } from './legal.controller';
import { AdminSupportController } from './admin-support.controller';
import { SupportService } from './support.service';

@Module({
  controllers: [SupportController, LegalController, AdminSupportController],
  providers: [SupportService],
  exports: [SupportService],
})
export class SupportModule {}
