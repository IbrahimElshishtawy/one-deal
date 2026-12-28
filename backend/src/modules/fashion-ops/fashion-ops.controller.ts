import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import {
  FashionCouponDiscountType,
  FashionReturnStatus,
  FashionReturnType,
  FashionSizeCategory,
  FashionSizeSystem,
} from '@prisma/client';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { FashionWorkspaceService } from './fashion-workspace.service';
import { FashionBuyerService } from './fashion-buyer.service';
import { FashionSellerService } from './fashion-seller.service';

@ApiTags('Fashion & Accessories — Production Workspace, Sizes, Wishlists, Variants & Returns')
@Controller('fashion')
@UseGuards(JwtAuthGuard)
@ApiBearerAuth()
export class FashionOpsController {
  constructor(
    private readonly workspaceService: FashionWorkspaceService,
    private readonly buyerService: FashionBuyerService,
    private readonly sellerService: FashionSellerService,
  ) {}

  // ---- Dynamic Workspace Drawer ----

  @Get('workspace/drawer')
  @ApiOperation({ summary: 'Get dynamic Fashion Buyer/Seller Drawer and active activities' })
  getDrawer(@CurrentUser() user: AuthenticatedUser) {
    return this.workspaceService.getWorkspaceDrawerConfig(user.id);
  }

  // ---- Viewing History ----

  @Get('viewed-history')
  listViewedHistory(@CurrentUser() user: AuthenticatedUser) {
    return this.buyerService.listViewedHistory(user.id);
  }

  @Post('viewed-history/:listingId')
  recordViewed(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.buyerService.recordViewedItem(user.id, listingId);
  }

  @Delete('viewed-history/:listingId')
  removeViewed(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.buyerService.removeViewedItem(user.id, listingId);
  }

  @Delete('viewed-history')
  clearViewed(@CurrentUser() user: AuthenticatedUser) {
    return this.buyerService.clearViewedHistory(user.id);
  }

  // ---- Wishlists ----

  @Get('wishlists')
  listWishlists(@CurrentUser() user: AuthenticatedUser) {
    return this.buyerService.listWishlists(user.id);
  }

  @Post('wishlists')
  @HttpCode(HttpStatus.CREATED)
  createWishlist(
    @CurrentUser() user: AuthenticatedUser,
    @Body() body: { name: string; occasion?: string; category?: string; isShareable?: boolean },
  ) {
    return this.buyerService.createWishlist(user.id, body);
  }

  @Post('wishlists/:wishlistId/items')
  addWishlistItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('wishlistId', ParseUUIDPipe) wishlistId: string,
    @Body() body: { listingId: string; variantId?: string; notes?: string },
  ) {
    return this.buyerService.addWishlistItem(user.id, wishlistId, body);
  }

  @Delete('wishlists/:wishlistId/items/:listingId')
  removeWishlistItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('wishlistId', ParseUUIDPipe) wishlistId: string,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.buyerService.removeWishlistItem(user.id, wishlistId, listingId);
  }

  // ---- Following Stores ----

  @Get('following')
  listFollowedStores(@CurrentUser() user: AuthenticatedUser) {
    return this.buyerService.listFollowedStores(user.id);
  }

  @Post('following/:storeAccountId')
  followStore(
    @CurrentUser() user: AuthenticatedUser,
    @Param('storeAccountId', ParseUUIDPipe) storeAccountId: string,
  ) {
    return this.buyerService.followStore(user.id, storeAccountId);
  }

  @Delete('following/:storeAccountId')
  unfollowStore(
    @CurrentUser() user: AuthenticatedUser,
    @Param('storeAccountId', ParseUUIDPipe) storeAccountId: string,
  ) {
    return this.buyerService.unfollowStore(user.id, storeAccountId);
  }

  // ---- My Sizes & Preferences ----

  @Get('sizes')
  listMySizes(@CurrentUser() user: AuthenticatedUser) {
    return this.buyerService.listMySizes(user.id);
  }

  @Post('sizes')
  @HttpCode(HttpStatus.CREATED)
  addSizeProfile(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      category: FashionSizeCategory;
      sizeSystem: FashionSizeSystem;
      sizeValue: string;
      brandName?: string;
      fitNote?: string;
      measurements?: Record<string, unknown>;
    },
  ) {
    return this.buyerService.upsertSizeProfile(user.id, body);
  }

  @Delete('sizes/:sizeId')
  deleteSizeProfile(
    @CurrentUser() user: AuthenticatedUser,
    @Param('sizeId', ParseUUIDPipe) sizeId: string,
  ) {
    return this.buyerService.deleteSizeProfile(user.id, sizeId);
  }

  @Get('preferences')
  getPreferences(@CurrentUser() user: AuthenticatedUser) {
    return this.buyerService.getPreferences(user.id);
  }

  @Patch('preferences')
  updatePreferences(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      favoriteColors?: string[];
      favoriteBrands?: string[];
      preferredStyles?: string[];
      preferredCategories?: string[];
      minPrice?: number | null;
      maxPrice?: number | null;
      useForPersonalization?: boolean;
    },
  ) {
    return this.buyerService.updatePreferences(user.id, body);
  }

  // ---- Coupons & Returns ----

  @Get('coupons')
  listAvailableCoupons() {
    return this.buyerService.listAvailableCoupons();
  }

  @Get('returns/my')
  listBuyerReturns(@CurrentUser() user: AuthenticatedUser) {
    return this.buyerService.listBuyerReturns(user.id);
  }

  @Post('returns')
  @HttpCode(HttpStatus.CREATED)
  createReturn(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      orderId: string;
      orderItemId: string;
      variantId?: string;
      returnType: FashionReturnType;
      quantity: number;
      reason: string;
      notes?: string;
      requestedSize?: string;
      requestedColor?: string;
      evidenceUrls?: string[];
    },
  ) {
    return this.buyerService.createReturnRequest(user.id, body);
  }

  // ---- Seller Operations ----

  @Post('seller/variants')
  @HttpCode(HttpStatus.CREATED)
  createVariant(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      listingId: string;
      sellerAccountId: string;
      sku?: string;
      size?: string;
      sizeSystem?: string;
      color?: string;
      material?: string;
      style?: string;
      imageUrl?: string;
      price: number;
      discountPrice?: number;
      availableQty: number;
    },
  ) {
    return this.sellerService.createVariant(user.id, body);
  }

  @Post('seller/coupons')
  @HttpCode(HttpStatus.CREATED)
  createSellerCoupon(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      storeAccountId: string;
      code: string;
      titleAr: string;
      titleEn?: string;
      discountType: FashionCouponDiscountType;
      discountValue: number;
      minOrderAmount?: number;
      maxDiscountAmount?: number;
      maxTotalUses?: number;
      startsAt: string;
      endsAt: string;
      terms?: string;
    },
  ) {
    return this.sellerService.createCoupon(user.id, body);
  }

  @Get('seller/returns')
  listSellerReturns(@CurrentUser() user: AuthenticatedUser) {
    return this.sellerService.listSellerReturns(user.id);
  }

  @Patch('seller/returns/:returnId/decide')
  decideSellerReturn(
    @CurrentUser() user: AuthenticatedUser,
    @Param('returnId', ParseUUIDPipe) returnId: string,
    @Body() body: { status: FashionReturnStatus; decisionNotes?: string },
  ) {
    return this.sellerService.decideReturnRequest(user.id, returnId, body);
  }
}
