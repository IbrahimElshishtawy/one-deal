import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdminCommerceController } from './admin-commerce.controller';
import { CommerceOperationsService } from './commerce-operations.service';
import { AdminPropertyOperationsController } from './admin-property-operations.controller';
import { PropertyOperationsService } from './property-operations.service';

@Module({
  imports: [PrismaModule, AdminAuthModule],
  controllers: [AdminCommerceController, AdminPropertyOperationsController],
  providers: [CommerceOperationsService, PropertyOperationsService],
  exports: [CommerceOperationsService, PropertyOperationsService],
})
export class CommerceOperationsModule {}
