import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CounterPurchaseOfferDto,
  CounterRentalOfferDto,
  ListRealEstateOffersQueryDto,
  RejectRealEstateOfferDto,
  SubmitPurchaseOfferDto,
  SubmitRentalOfferDto,
  WithdrawRealEstateOfferDto,
} from './dto/real-estate-offers.dto';
import { RealEstateOffersService } from './real-estate-offers.service';

@ApiTags('Real Estate Purchase & Rental Offers')
@ApiBearerAuth('BearerAuth')
@Controller('real-estate/offers')
@UseGuards(JwtAuthGuard)
export class RealEstateOffersController {
  constructor(private readonly service: RealEstateOffersService) {}

  @Post('purchase')
  @UseGuards(RateLimitGuard)
  @RateLimit(20, 60)
  @HttpCode(HttpStatus.CREATED)
  submitPurchaseOffer(
    @Req() req: { user: { id: string } },
    @Body() dto: SubmitPurchaseOfferDto,
  ) {
    return this.service.submitPurchaseOffer(req.user.id, dto);
  }

  @Post('rental')
  @UseGuards(RateLimitGuard)
  @RateLimit(20, 60)
  @HttpCode(HttpStatus.CREATED)
  submitRentalOffer(
    @Req() req: { user: { id: string } },
    @Body() dto: SubmitRentalOfferDto,
  ) {
    return this.service.submitRentalOffer(req.user.id, dto);
  }

  @Post(':workflowId/counter/purchase')
  @UseGuards(RateLimitGuard)
  @RateLimit(30, 60)
  @HttpCode(HttpStatus.CREATED)
  counterPurchaseOffer(
    @Req() req: { user: { id: string } },
    @Param('workflowId', ParseUUIDPipe) workflowId: string,
    @Body() dto: CounterPurchaseOfferDto,
  ) {
    return this.service.counterPurchaseOffer(req.user.id, workflowId, dto);
  }

  @Post(':workflowId/counter/rental')
  @UseGuards(RateLimitGuard)
  @RateLimit(30, 60)
  @HttpCode(HttpStatus.CREATED)
  counterRentalOffer(
    @Req() req: { user: { id: string } },
    @Param('workflowId', ParseUUIDPipe) workflowId: string,
    @Body() dto: CounterRentalOfferDto,
  ) {
    return this.service.counterRentalOffer(req.user.id, workflowId, dto);
  }

  @Post(':workflowId/accept')
  @HttpCode(HttpStatus.OK)
  acceptOffer(
    @Req() req: { user: { id: string } },
    @Param('workflowId', ParseUUIDPipe) workflowId: string,
  ) {
    return this.service.acceptOffer(req.user.id, workflowId);
  }

  @Post(':workflowId/reject')
  @HttpCode(HttpStatus.OK)
  rejectOffer(
    @Req() req: { user: { id: string } },
    @Param('workflowId', ParseUUIDPipe) workflowId: string,
    @Body() dto: RejectRealEstateOfferDto,
  ) {
    return this.service.rejectOffer(req.user.id, workflowId, dto);
  }

  @Post(':workflowId/withdraw')
  @HttpCode(HttpStatus.OK)
  withdrawOffer(
    @Req() req: { user: { id: string } },
    @Param('workflowId', ParseUUIDPipe) workflowId: string,
    @Body() dto: WithdrawRealEstateOfferDto,
  ) {
    return this.service.withdrawOffer(req.user.id, workflowId, dto);
  }

  @Post(':workflowId/convert-transaction')
  @HttpCode(HttpStatus.OK)
  convertToTransaction(
    @Req() req: { user: { id: string } },
    @Param('workflowId', ParseUUIDPipe) workflowId: string,
  ) {
    return this.service.convertToTransaction(req.user.id, workflowId);
  }

  @Get('my')
  listMyOffers(
    @Req() req: { user: { id: string } },
    @Query() query: ListRealEstateOffersQueryDto,
  ) {
    return this.service.listBuyerOffers(req.user.id, query);
  }

  @Get('incoming')
  listIncomingOffers(
    @Req() req: { user: { id: string } },
    @Query() query: ListRealEstateOffersQueryDto,
  ) {
    return this.service.listIncomingOffers(req.user.id, query);
  }

  @Get(':workflowId')
  getOfferDetail(
    @Req() req: { user: { id: string } },
    @Param('workflowId', ParseUUIDPipe) workflowId: string,
  ) {
    return this.service.getOfferDetail(req.user.id, workflowId, false);
  }
}
