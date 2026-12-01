import { Global, Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { RedisModule } from '../../core/redis/redis.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { MobileConfigController } from './mobile-config.controller';
import { MobileConfigService } from './mobile-config.service';

@Global()
@Module({
  imports: [PrismaModule, RedisModule, AdminAuthModule],
  controllers: [MobileConfigController],
  providers: [MobileConfigService],
  exports: [MobileConfigService],
})
export class MobileConfigModule {}
