import { Module } from '@nestjs/common';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import {
  AppUpdateAdminController,
  AppUpdatePublicController,
} from './app-update.controller';
import { AppUpdateService } from './app-update.service';

@Module({
  imports: [AdminAuthModule],
  controllers: [AppUpdatePublicController, AppUpdateAdminController],
  providers: [AppUpdateService],
  exports: [AppUpdateService],
})
export class AppUpdateModule {}
