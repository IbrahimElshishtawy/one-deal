import React from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { AuthProvider, useAuth } from './core/auth/AuthContext';
import { PagePermissionGuard } from './core/auth/PermissionGate';
import { I18nProvider } from './core/i18n/I18nContext';
import { ThemeProvider } from './core/theme/ThemeContext';
import { AppShell } from './components/AppShell';
import { ToastProvider } from './components/ToastContext';
import { LoadingState } from './components/ui';
import { LoginPage } from './features/auth/LoginPage';
import { SecurityProfilePage } from './features/auth/SecurityProfilePage';
import { OverviewPage } from './features/overview/OverviewPage';
import { UleManagementPage } from './features/ule/pages/UleManagementPage';
import { UsersPage } from './features/users/UsersPage';
import { ListingsPage } from './features/listings/ListingsPage';
import { OrdersPage } from './features/orders/OrdersPage';
import { CommerceOperationsPage } from './features/commerce-operations/CommerceOperationsPage';
import { TransactionControlCenterPage } from './features/transactions/TransactionControlCenterPage';
import { TransactionWorkflowsPage } from './features/transactions/TransactionWorkflowsPage';
import { TransactionStatusesPage } from './features/transactions/TransactionStatusesPage';
import { TransactionAgreementsPage } from './features/transactions/TransactionAgreementsPage';
import { TransactionPaymentsPage } from './features/transactions/TransactionPaymentsPage';
import { DisputeResolutionQueuePage } from './features/transactions/DisputeResolutionQueuePage';
import { ElectronicsDecorManagementPage } from './features/electronics-decor/ElectronicsDecorManagementPage';
import { PropertyOperationsPage } from './features/property-operations/PropertyOperationsPage';
import { ViewingsPage } from './features/viewings/ViewingsPage';
import { RealEstateOperationsPage } from './features/real-estate-operations/RealEstateOperationsPage';
import { CategoriesPage } from './features/categories/CategoriesPage';
import { AutomotiveOpsPage } from './features/automotive/AutomotiveOpsPage';
import { AutomotiveEcosystemPage } from './features/automotive/AutomotiveEcosystemPage';
import { MaintenanceCenterAdminPage } from './features/automotive/MaintenanceCenterAdminPage';
import { EngineeringOpsPage } from './features/engineering-ops/EngineeringOpsPage';
import { FilterBuilderPage } from './features/filters/FilterBuilderPage';
import { ReportsPage } from './features/reports/ReportsPage';
import { VerificationPage } from './features/verification/VerificationPage';
import { SellerDepartmentPermissionsPage } from './features/verification/SellerDepartmentPermissionsPage';
import { MessagingOversightPage } from './features/messaging/MessagingOversightPage';
import { NotificationsPage } from './features/notifications/NotificationsPage';
import { CmsPage } from './features/cms/CmsPage';
import { AnalyticsPage } from './features/analytics/AnalyticsPage';
import { AdminAccountsPage } from './features/admins/AdminAccountsPage';
import { RolesPermissionsPage } from './features/roles/RolesPermissionsPage';
import { AuditLogsPage } from './features/audit-logs/AuditLogsPage';
import { SystemHealthPage } from './features/system-health/SystemHealthPage';
import { FeatureFlagsPage } from './features/feature-flags/FeatureFlagsPage';
import { PlatformSettingsPage } from './features/settings/PlatformSettingsPage';
import { AppUpdatesPage } from './features/app-updates/AppUpdatesPage';
import { OtaUpdatesPage } from './features/ota-updates/OtaUpdatesPage';
import { MobileAppControlPage } from './features/mobile-config/MobileAppControlPage';
import { NavigationManagementPage } from './features/mobile-config/NavigationManagementPage';
import { NavigationExperiencePage } from './features/navigation-experience/NavigationExperiencePage';
import { AdPlacementsPage } from './features/ad-placements/AdPlacementsPage';
import { CustomerSupportPage } from './features/support-ops/CustomerSupportPage';
import { CallCenterPage } from './features/support-ops/CallCenterPage';
import { LiveChatPage } from './features/support-ops/LiveChatPage';
import { KnowledgeBasePage } from './features/support-ops/KnowledgeBasePage';
import { OnboardingManagementPage } from './features/cms-builder/OnboardingManagementPage';
import { WelcomeScreenPage } from './features/welcome-screen/WelcomeScreenPage';
import { AuthSecuritySettingsPage } from './features/cms-builder/AuthSecuritySettingsPage';
import { HomeScreenBuilderPage } from './features/cms-builder/HomeScreenBuilderPage';
import { HomeShortcutsPage } from './features/cms-builder/HomeShortcutsPage';
import { HomeBannersPage } from './features/cms-builder/HomeBannersPage';
import { ConfigHistoryPage } from './features/cms-builder/ConfigHistoryPage';
import { NativeBrandingPage } from './features/cms-builder/NativeBrandingPage';
import { WhatsAppManagementPage } from './features/whatsapp/WhatsAppManagementPage';
import { OtpChannelsPage } from './features/whatsapp/OtpChannelsPage';
import { SmsSettingsPage } from './features/settings/SmsSettingsPage';
import { EmailSettingsPage } from './features/settings/EmailSettingsPage';
import { MarketOverviewPage } from './features/intelligence/pages/MarketOverviewPage';
import { ProductIntelligencePage } from './features/intelligence/pages/ProductIntelligencePage';
import { AudienceInsightsPage } from './features/intelligence/pages/AudienceInsightsPage';
import { CommercialOperationsPage } from './features/intelligence/pages/CommercialOperationsPage';
import { ReelsManagementPage } from './features/reels/ReelsManagementPage';

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      retry: 1,
      staleTime: 15_000,
      refetchOnWindowFocus: false,
    },
  },
});

function ProtectedRoutes() {
  const { isAuthenticated, isLoading } = useAuth();

  if (isLoading) {
    return (
      <div className="flex min-h-screen items-center justify-center">
        <LoadingState />
      </div>
    );
  }

  if (!isAuthenticated) {
    return (
      <Routes>
        <Route path="/login" element={<LoginPage />} />
        <Route path="*" element={<Navigate to="/login" replace />} />
      </Routes>
    );
  }

  return (
    <Routes>
      <Route path="/login" element={<Navigate to="/" replace />} />
      <Route element={<AppShell />}>
        <Route
          path="/"
          element={
            <PagePermissionGuard permission="analytics.read">
              <OverviewPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/ule"
          element={
            <PagePermissionGuard
              anyOf={[
                'listing_templates.view',
                'listing_attributes.manage',
                'listing_actions.manage',
              ]}
            >
              <UleManagementPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/intelligence"
          element={
            <PagePermissionGuard permission="analytics.read">
              <MarketOverviewPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/intelligence/products"
          element={
            <PagePermissionGuard permission="analytics.read">
              <ProductIntelligencePage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/intelligence/audience"
          element={
            <PagePermissionGuard permission="analytics.read">
              <AudienceInsightsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/intelligence/commercial"
          element={
            <PagePermissionGuard permission="analytics.read">
              <CommercialOperationsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/welcome-screen"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <WelcomeScreenPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/mobile-app"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <MobileAppControlPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/navigation"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <NavigationManagementPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/navigation-experience"
          element={
            <PagePermissionGuard permission="navigation.view">
              <NavigationExperiencePage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/users"
          element={
            <PagePermissionGuard permission="users.read">
              <UsersPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/listings"
          element={
            <PagePermissionGuard permission="listings.read">
              <ListingsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/commerce-operations"
          element={
            <PagePermissionGuard permission="orders.read">
              <CommerceOperationsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/transactions"
          element={
            <PagePermissionGuard permission="transactions.read">
              <TransactionControlCenterPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/transactions/workflows"
          element={
            <PagePermissionGuard permission="transactions.workflow.read">
              <TransactionWorkflowsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/transactions/statuses"
          element={
            <PagePermissionGuard permission="transactions.workflow.read">
              <TransactionStatusesPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/transactions/agreements"
          element={
            <PagePermissionGuard permission="transactions.read">
              <TransactionAgreementsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/transactions/payments"
          element={
            <PagePermissionGuard permission="transactions.read">
              <TransactionPaymentsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/transactions/disputes"
          element={
            <PagePermissionGuard permission="transactions.read">
              <DisputeResolutionQueuePage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/electronics-decor"
          element={
            <PagePermissionGuard permission="settings.read">
              <ElectronicsDecorManagementPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/property-operations"
          element={
            <PagePermissionGuard permission="listings.read">
              <PropertyOperationsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/orders"
          element={
            <PagePermissionGuard permission="orders.read">
              <OrdersPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/viewings"
          element={
            <PagePermissionGuard anyOf={['viewings.read', 'listings.read']}>
              <ViewingsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/real-estate-operations"
          element={
            <PagePermissionGuard anyOf={['viewings.read', 'listings.read', 'orders.read']}>
              <RealEstateOperationsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/ad-placements"
          element={
            <PagePermissionGuard permission="ad_placements.read">
              <AdPlacementsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/categories"
          element={
            <PagePermissionGuard permission="categories.read">
              <CategoriesPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/engineering-ops"
          element={
            <PagePermissionGuard
              anyOf={[
                'engineering.projects.read',
                'engineering.appointments.read',
                'engineering.providers.review',
                'engineering.disputes.manage',
                'engineering.section_config.manage',
              ]}
            >
              <EngineeringOpsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/automotive-maintenance-center"
          element={
            <PagePermissionGuard
              anyOf={[
                'automotive.reports.read',
                'automotive.maintenance.read',
                'automotive.settings.manage',
              ]}
            >
              <MaintenanceCenterAdminPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/automotive-ecosystem"
          element={
            <PagePermissionGuard
              anyOf={[
                'automotive.reports.read',
                'automotive.vehicles.read',
                'automotive.inspections.read',
                'automotive.maintenance.read',
                'automotive.settings.manage',
              ]}
            >
              <AutomotiveEcosystemPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/automotive-ops"
          element={
            <PagePermissionGuard
              anyOf={[
                'automotive.emergency.read',
                'automotive.maintenance.read',
                'automotive.sellers.read',
                'services.featured.read',
                'listings.details_config.read',
              ]}
            >
              <AutomotiveOpsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/filters"
          element={
            <PagePermissionGuard permission="categories.read">
              <FilterBuilderPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/reports"
          element={
            <PagePermissionGuard permission="reports.read">
              <ReportsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/verification"
          element={
            <PagePermissionGuard permission="verification.read">
              <VerificationPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/seller-permissions"
          element={
            <PagePermissionGuard permission="verification.read">
              <SellerDepartmentPermissionsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/messaging"
          element={
            <PagePermissionGuard permission="messaging.complaints.read">
              <MessagingOversightPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/call-center"
          element={
            <PagePermissionGuard permission="call_center.read">
              <CallCenterPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/support-tickets"
          element={
            <PagePermissionGuard permission="support.tickets.read">
              <CustomerSupportPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/live-chat"
          element={
            <PagePermissionGuard permission="live_chat.read">
              <LiveChatPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/knowledge-base"
          element={
            <PagePermissionGuard permission="knowledge_base.read">
              <KnowledgeBasePage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/notifications"
          element={
            <PagePermissionGuard permission="notifications.read">
              <NotificationsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/whatsapp"
          element={
            <PagePermissionGuard permission="whatsapp.read">
              <WhatsAppManagementPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/otp-channels"
          element={
            <PagePermissionGuard permission="whatsapp.read">
              <OtpChannelsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/sms-settings"
          element={
            <PagePermissionGuard permission="settings.read">
              <SmsSettingsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/email-settings"
          element={
            <PagePermissionGuard permission="settings.read">
              <EmailSettingsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/cms"
          element={
            <PagePermissionGuard permission="cms.read">
              <CmsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/analytics"
          element={
            <PagePermissionGuard permission="analytics.read">
              <AnalyticsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/admins"
          element={
            <PagePermissionGuard permission="admins.read">
              <AdminAccountsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/roles"
          element={
            <PagePermissionGuard permission="roles.read">
              <RolesPermissionsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/audit-logs"
          element={
            <PagePermissionGuard permission="audit_logs.read">
              <AuditLogsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/system-health"
          element={
            <PagePermissionGuard permission="system_health.read">
              <SystemHealthPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/feature-flags"
          element={
            <PagePermissionGuard permission="feature_flags.read">
              <FeatureFlagsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/ota-updates"
          element={
            <PagePermissionGuard permission="settings.read">
              <OtaUpdatesPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/app-updates"
          element={
            <PagePermissionGuard permission="settings.read">
              <AppUpdatesPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/onboarding-cms"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <OnboardingManagementPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/auth-settings"
          element={
            <PagePermissionGuard permission="settings.read">
              <AuthSecuritySettingsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/home-builder"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <HomeScreenBuilderPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/home-shortcuts"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <HomeShortcutsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/home-banners"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <HomeBannersPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/config-history"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <ConfigHistoryPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/native-branding"
          element={
            <PagePermissionGuard permission="mobile_config.read">
              <NativeBrandingPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/settings"
          element={
            <PagePermissionGuard permission="settings.read">
              <PlatformSettingsPage />
            </PagePermissionGuard>
          }
        />
        <Route
          path="/reels"
          element={
            <PagePermissionGuard
              anyOf={['reels.read', 'listings.moderate', 'analytics.read']}
            >
              <ReelsManagementPage />
            </PagePermissionGuard>
          }
        />
        <Route path="/security" element={<SecurityProfilePage />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}

export function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <ThemeProvider>
        <I18nProvider>
          <ToastProvider>
            <AuthProvider>
              <BrowserRouter>
                <ProtectedRoutes />
              </BrowserRouter>
            </AuthProvider>
          </ToastProvider>
        </I18nProvider>
      </ThemeProvider>
    </QueryClientProvider>
  );
}

export default App;
