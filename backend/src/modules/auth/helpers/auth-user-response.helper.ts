import { PrismaService } from '../../../core/database/prisma.service';

export interface ActiveSellerAccountSummary {
  id: string;
  accountType: string;
  displayName: string;
  verificationStatus?: string;
  role: string;
}

export interface AuthUserPayload {
  id: string;
  phone: string | null;
  fullName: string | null;
  role: 'USER';
  roles: string[];
  sellerStatus: string;
  canSell: boolean;
  avatarUrl: string | null;
  isPhoneVerified: boolean;
}

export async function resolveApprovedSellerAccount(
  prisma: PrismaService,
  userId: string,
  sellerStatus: string | null | undefined,
  includeVerificationStatus = false,
): Promise<ActiveSellerAccountSummary | null> {
  if (sellerStatus !== 'APPROVED') {
    return null;
  }

  const ownedMembership = await prisma.accountMember.findFirst({
    where: {
      userId,
      role: 'owner',
      account: {
        isActive: true,
        deletedAt: null,
        verificationStatus: 'approved',
      },
    },
    include: { account: true },
  });

  if (!ownedMembership || !ownedMembership.account) {
    return null;
  }

  return {
    id: ownedMembership.accountId,
    accountType: ownedMembership.account.accountType,
    displayName: ownedMembership.account.displayName,
    ...(includeVerificationStatus
      ? { verificationStatus: ownedMembership.account.verificationStatus }
      : {}),
    role: ownedMembership.role,
  };
}

export function buildAuthUserPayload(user: {
  id: string;
  phone: string | null;
  fullName: string | null;
  sellerStatus?: string | null;
  avatarUrl: string | null;
  isPhoneVerified: boolean;
}): AuthUserPayload {
  const sellerStatus = user.sellerStatus ?? 'NOT_REQUESTED';
  const isApprovedSeller = sellerStatus === 'APPROVED';

  return {
    id: user.id,
    phone: user.phone,
    fullName: user.fullName,
    role: 'USER',
    roles: isApprovedSeller ? ['BUYER', 'SELLER'] : ['BUYER'],
    sellerStatus,
    canSell: isApprovedSeller,
    avatarUrl: user.avatarUrl,
    isPhoneVerified: user.isPhoneVerified,
  };
}
