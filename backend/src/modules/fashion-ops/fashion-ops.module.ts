import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { FashionWorkspaceService } from './fashion-workspace.service';
import { FashionBuyerService } from './fashion-buyer.service';
import { FashionSellerService } from './fashion-seller.service';
import { FashionOpsController } from './fashion-ops.controller';

@Module({
  imports: [PrismaModule],
  controllers: [FashionOpsController],
  providers: [FashionWorkspaceService, FashionBuyerService, FashionSellerService],
  exports: [FashionWorkspaceService, FashionBuyerService, FashionSellerService],
})
export class FashionOpsModule {}
