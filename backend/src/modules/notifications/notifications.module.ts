import { Module } from '@nestjs/common';
import { NotificationsController } from './notifications.controller';
import { NotificationsService } from './notifications.service';
import { AdminNotificationManagementService } from './admin-notification-management.service';
import { AuthModule } from '../auth/auth.module';

@Module({
  imports: [AuthModule],
  controllers: [NotificationsController],
  providers: [NotificationsService, AdminNotificationManagementService],
  exports: [NotificationsService, AdminNotificationManagementService],
})
export class NotificationsModule {}
