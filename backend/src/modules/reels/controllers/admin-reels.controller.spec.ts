import { ForbiddenException } from '@nestjs/common';
import { AdminReelsController } from './admin-reels.controller';

describe('AdminReelsController moderation authorization', () => {
  const service = {
    moderateReel: jest.fn().mockResolvedValue({ id: 'reel-1' }),
  };
  const controller = new AdminReelsController(service as any);
  const staff = (permissions: string[]) => ({
    id: 'staff-1',
    staffId: 'staff-1',
    actorType: 'staff' as const,
    email: 'moderator@example.test',
    fullName: 'Moderator',
    roleId: 1,
    role: 'reviewer',
    permissions,
    mfaVerified: true,
  });

  beforeEach(() => {
    service.moderateReel.mockClear();
  });

  it('does not allow read-only staff to moderate', async () => {
    expect(() =>
      controller.moderateReel(
        '00000000-0000-4000-8000-000000000001',
        staff(['reels.read']),
        { action: 'APPROVE' },
      ),
    ).toThrow(ForbiddenException);
    expect(service.moderateReel).not.toHaveBeenCalled();
  });

  it('allows action-specific permission only for its moderation action', async () => {
    await expect(
      controller.moderateReel(
        '00000000-0000-4000-8000-000000000001',
        staff(['reels.reject']),
        { action: 'REJECT', reason: 'Policy violation' },
      ),
    ).resolves.toEqual({ id: 'reel-1' });
    expect(service.moderateReel).toHaveBeenCalledWith(
      '00000000-0000-4000-8000-000000000001',
      'staff-1',
      'REJECT',
      'Policy violation',
    );
  });

  it('does not let a reject-only reviewer approve reels', async () => {
    expect(() =>
      controller.moderateReel(
        '00000000-0000-4000-8000-000000000001',
        staff(['reels.reject']),
        { action: 'APPROVE' },
      ),
    ).toThrow(ForbiddenException);
  });
});
