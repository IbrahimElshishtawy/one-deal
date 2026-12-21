import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdminCommerceController } from './admin-commerce.controller';
import { CommerceOperationsService } from './commerce-operations.service';

@Module({
  imports: [PrismaModule, AdminAuthModule],
  controllers: [AdminCommerceController],
  providers: [CommerceOperationsService],
  exports: [CommerceOperationsService],
})
export class CommerceOperationsModule {}
