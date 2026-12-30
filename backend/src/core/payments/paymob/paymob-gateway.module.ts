import { Global, Module } from '@nestjs/common';
import { PaymobGatewayConfig } from './paymob.config';
import { PaymobGatewayService } from './paymob-gateway.service';

@Global()
@Module({
  providers: [PaymobGatewayConfig, PaymobGatewayService],
  exports: [PaymobGatewayConfig, PaymobGatewayService],
})
export class PaymobGatewayModule {}
