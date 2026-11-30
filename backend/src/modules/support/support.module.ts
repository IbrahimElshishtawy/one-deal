import { Module } from '@nestjs/common';
import { SupportController } from './support.controller';
import { LegalController } from './legal.controller';
import { SupportService } from './support.service';

@Module({
  controllers: [SupportController, LegalController],
  providers: [SupportService],
  exports: [SupportService],
})
export class SupportModule {}
