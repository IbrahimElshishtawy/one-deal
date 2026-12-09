import { Global, Module } from '@nestjs/common';
import { AuthPolicyController } from './auth-policy.controller';
import { AuthPolicyService } from './auth-policy.service';

@Global()
@Module({
  controllers: [AuthPolicyController],
  providers: [AuthPolicyService],
  exports: [AuthPolicyService],
})
export class AuthPolicyModule {}
