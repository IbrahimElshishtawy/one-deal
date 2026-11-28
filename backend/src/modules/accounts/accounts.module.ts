import { Module } from '@nestjs/common';
import { AccountsController } from './accounts.controller';
import { AccountsService } from './accounts.service';
import { SellerApplicationController } from './controllers/seller-application.controller';
import { AdminSellerApplicationsController } from './controllers/admin-seller-applications.controller';
import { AdminSellerCategoryPermissionsController } from './controllers/admin-seller-category-permissions.controller';
import { SellerApplicationService } from './services/seller-application.service';
import { SellerCategoryPermissionsService } from './services/seller-category-permissions.service';
import { PrivateDocumentStorageService } from './services/private-document-storage.service';
import { SensitiveDataCryptoService } from './services/sensitive-data-crypto.service';
import { SellerVerificationRequirementsService } from './services/seller-verification-requirements.service';
import { SellerAuthorizationGuard } from './guards/seller-authorization.guard';
import { AuthModule } from '../auth/auth.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { NotificationsModule } from '../notifications/notifications.module';

@Module({
  imports: [AuthModule, AdminAuthModule, NotificationsModule],
  controllers: [
    AccountsController,
    SellerApplicationController,
    AdminSellerApplicationsController,
    AdminSellerCategoryPermissionsController,
  ],
  providers: [
    AccountsService,
    SellerApplicationService,
    SellerCategoryPermissionsService,
    PrivateDocumentStorageService,
    SensitiveDataCryptoService,
    SellerVerificationRequirementsService,
    SellerAuthorizationGuard,
  ],
  exports: [
    AccountsService,
    SellerApplicationService,
    SellerCategoryPermissionsService,
    PrivateDocumentStorageService,
    SensitiveDataCryptoService,
    SellerVerificationRequirementsService,
    SellerAuthorizationGuard,
  ],
})
export class AccountsModule {}
