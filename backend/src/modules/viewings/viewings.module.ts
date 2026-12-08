import { Module } from '@nestjs/common';
import { AccountsModule } from '../accounts/accounts.module';
import { OptionalJwtAuthGuard } from './guards/optional-jwt-auth.guard';
import { SellerViewingsController } from './seller-viewings.controller';
import { UserViewingsController } from './user-viewings.controller';
import { ViewingsController } from './viewings.controller';
import { ViewingsService } from './viewings.service';

@Module({
  imports: [AccountsModule],
  controllers: [
    ViewingsController,
    SellerViewingsController,
    UserViewingsController,
  ],
  providers: [ViewingsService, OptionalJwtAuthGuard],
  exports: [ViewingsService],
})
export class ViewingsModule {}
