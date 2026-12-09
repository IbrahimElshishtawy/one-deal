import { Module } from '@nestjs/common';
import { HomeCmsController } from './home-cms.controller';
import { HomeCmsService } from './home-cms.service';

@Module({
  controllers: [HomeCmsController],
  providers: [HomeCmsService],
  exports: [HomeCmsService],
})
export class HomeCmsModule {}
