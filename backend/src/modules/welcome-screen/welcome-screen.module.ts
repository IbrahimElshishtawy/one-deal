import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { RedisModule } from '../../core/redis/redis.module';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { WelcomeScreenController } from './welcome-screen.controller';
import { WelcomeComponentsController } from './welcome-components.controller';
import { WelcomeScreenService } from './welcome-screen.service';
import { WelcomeComponentsService } from './welcome-components.service';

@Module({
  imports: [PrismaModule, RedisModule, AdminAuthModule],
  controllers: [WelcomeScreenController, WelcomeComponentsController],
  providers: [
    WelcomeScreenService,
    WelcomeComponentsService,
    SecurityAuditService,
  ],
  exports: [WelcomeScreenService, WelcomeComponentsService],
})
export class WelcomeScreenModule {}
