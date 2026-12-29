import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CreateEngineeringLocationDto,
  ListEngineeringLocationsQueryDto,
  UpdateEngineeringLocationDto,
} from './dto/engineering-location.dto';

export const ENGINEERING_SECTION_SLUG = 'services';

@Injectable()
export class EngineeringLocationsService {
  constructor(private readonly prisma: PrismaService) {}

  async listMyLocations(
    userId: string,
    query: ListEngineeringLocationsQueryDto,
  ) {
    const page = query.page ?? 1;
    const limit = Math.min(query.limit ?? 20, 50);
    const skip = (page - 1) * limit;

    const where = {
      userId,
      sectionSlug: ENGINEERING_SECTION_SLUG,
    };

    const [items, total] = await Promise.all([
      this.prisma.engineeringSavedLocation.findMany({
        where,
        orderBy: [{ isDefault: 'desc' }, { updatedAt: 'desc' }],
        skip,
        take: limit,
      }),
      this.prisma.engineeringSavedLocation.count({ where }),
    ]);

    return {
      items,
      meta: {
        page,
        limit,
        total,
        hasMore: skip + items.length < total,
      },
    };
  }

  async createLocation(userId: string, dto: CreateEngineeringLocationDto) {
    return this.prisma.$transaction(async (tx) => {
      const existingCount = await tx.engineeringSavedLocation.count({
        where: { userId, sectionSlug: ENGINEERING_SECTION_SLUG },
      });
      const shouldBeDefault = dto.isDefault === true || existingCount === 0;

      if (shouldBeDefault) {
        await tx.engineeringSavedLocation.updateMany({
          where: {
            userId,
            sectionSlug: ENGINEERING_SECTION_SLUG,
            isDefault: true,
          },
          data: { isDefault: false },
        });
      }

      return tx.engineeringSavedLocation.create({
        data: {
          userId,
          sectionSlug: ENGINEERING_SECTION_SLUG,
          label: dto.label.trim(),
          locationType: dto.locationType,
          address: dto.address.trim(),
          governorateName: dto.governorateName?.trim() || null,
          cityName: dto.cityName?.trim() || null,
          latitude: dto.latitude,
          longitude: dto.longitude,
          placeId: dto.placeId?.trim() || null,
          notes: dto.notes?.trim() || null,
          isDefault: shouldBeDefault,
        },
      });
    });
  }

  async updateLocation(
    userId: string,
    locationId: string,
    dto: UpdateEngineeringLocationDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.engineeringSavedLocation.findFirst({
        where: {
          id: locationId,
          userId,
          sectionSlug: ENGINEERING_SECTION_SLUG,
        },
      });

      if (!existing) {
        throw new NotFoundException('Engineering saved location not found');
      }

      if (dto.isDefault === true && !existing.isDefault) {
        await tx.engineeringSavedLocation.updateMany({
          where: {
            userId,
            sectionSlug: ENGINEERING_SECTION_SLUG,
            isDefault: true,
            id: { not: locationId },
          },
          data: { isDefault: false },
        });
      }

      return tx.engineeringSavedLocation.update({
        where: { id: locationId },
        data: {
          ...(dto.label !== undefined ? { label: dto.label.trim() } : {}),
          ...(dto.locationType !== undefined
            ? { locationType: dto.locationType }
            : {}),
          ...(dto.address !== undefined ? { address: dto.address.trim() } : {}),
          ...(dto.governorateName !== undefined
            ? { governorateName: dto.governorateName?.trim() || null }
            : {}),
          ...(dto.cityName !== undefined
            ? { cityName: dto.cityName?.trim() || null }
            : {}),
          ...(dto.latitude !== undefined ? { latitude: dto.latitude } : {}),
          ...(dto.longitude !== undefined ? { longitude: dto.longitude } : {}),
          ...(dto.placeId !== undefined
            ? { placeId: dto.placeId?.trim() || null }
            : {}),
          ...(dto.notes !== undefined
            ? { notes: dto.notes?.trim() || null }
            : {}),
          ...(dto.isDefault !== undefined ? { isDefault: dto.isDefault } : {}),
        },
      });
    });
  }

  async setDefaultLocation(userId: string, locationId: string) {
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.engineeringSavedLocation.findFirst({
        where: {
          id: locationId,
          userId,
          sectionSlug: ENGINEERING_SECTION_SLUG,
        },
      });

      if (!existing) {
        throw new NotFoundException('Engineering saved location not found');
      }

      await tx.engineeringSavedLocation.updateMany({
        where: {
          userId,
          sectionSlug: ENGINEERING_SECTION_SLUG,
          isDefault: true,
          id: { not: locationId },
        },
        data: { isDefault: false },
      });

      return tx.engineeringSavedLocation.update({
        where: { id: locationId },
        data: { isDefault: true },
      });
    });
  }

  async deleteLocation(userId: string, locationId: string) {
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.engineeringSavedLocation.findFirst({
        where: {
          id: locationId,
          userId,
          sectionSlug: ENGINEERING_SECTION_SLUG,
        },
      });

      if (!existing) {
        throw new NotFoundException('Engineering saved location not found');
      }

      await tx.engineeringSavedLocation.delete({
        where: { id: locationId },
      });

      // If the deleted location was default, promote the most recently updated remaining location
      if (existing.isDefault) {
        const nextDefault = await tx.engineeringSavedLocation.findFirst({
          where: { userId, sectionSlug: ENGINEERING_SECTION_SLUG },
          orderBy: { updatedAt: 'desc' },
        });
        if (nextDefault) {
          await tx.engineeringSavedLocation.update({
            where: { id: nextDefault.id },
            data: { isDefault: true },
          });
        }
      }

      return { deleted: true, id: locationId };
    });
  }
}
