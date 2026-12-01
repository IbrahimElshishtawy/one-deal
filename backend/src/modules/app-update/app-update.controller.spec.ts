import { Reflector } from '@nestjs/core';
import {
  AppUpdateAdminController,
  AppUpdatePublicController,
} from './app-update.controller';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { PERMISSIONS_KEY } from '../admin-auth/decorators/permissions.decorator';
import { RATE_LIMIT_KEY, RateLimitGuard } from '../../core/guards/rate-limit.guard';

describe('AppUpdate Controllers Security & Metadata', () => {
  const reflector = new Reflector();

  it('public controller has RateLimitGuard and no admin auth guard', () => {
    const guards = Reflect.getMetadata(
      '__guards__',
      AppUpdatePublicController.prototype.getPolicy,
    );
    expect(guards).toContain(RateLimitGuard);

    const rateLimit = reflector.get(
      RATE_LIMIT_KEY,
      AppUpdatePublicController.prototype.getPolicy,
    );
    expect(rateLimit).toBeDefined();
    expect(rateLimit.limit).toBe(60);
  });

  it('admin controller requires AdminJwtAuthGuard, PermissionsGuard, and settings permissions', () => {
    const classGuards = Reflect.getMetadata(
      '__guards__',
      AppUpdateAdminController,
    );
    expect(classGuards).toContain(AdminJwtAuthGuard);
    expect(classGuards).toContain(PermissionsGuard);

    const readPerms = reflector.get(
      PERMISSIONS_KEY,
      AppUpdateAdminController.prototype.getAllPolicies,
    );
    expect(readPerms).toEqual(['settings.read']);

    const updatePerms = reflector.get(
      PERMISSIONS_KEY,
      AppUpdateAdminController.prototype.upsertPolicy,
    );
    expect(updatePerms).toEqual(['settings.update']);
  });
});
