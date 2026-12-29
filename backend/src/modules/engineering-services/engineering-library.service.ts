import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  EngineeringFileVisibility,
  EngineeringMemberStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  AddFileVersionDto,
  CreateProjectFileDto,
  ListProjectFilesQueryDto,
  UpdateFileVisibilityDto,
} from './dto/engineering-budget-library.dto';
import { ENGINEERING_SECTION_SLUG } from './engineering-locations.service';

const ALLOWED_ENGINEERING_MIME_TYPES = new Set([
  'application/pdf',
  'image/jpeg',
  'image/png',
  'image/webp',
  'application/acad',
  'application/x-autocad',
  'image/vnd.dwg',
  'image/vnd.dxf',
  'application/dxf',
  'application/zip',
  'application/octet-stream',
]);

@Injectable()
export class EngineeringLibraryService {
  constructor(private readonly prisma: PrismaService) {}

  private validateFileMime(mimeType: string) {
    const normalized = mimeType.toLowerCase().trim();
    if (!ALLOWED_ENGINEERING_MIME_TYPES.has(normalized)) {
      throw new BadRequestException(
        `Unsupported engineering file type: ${mimeType}`,
      );
    }
  }

  private async assertProjectAccess(
    projectId: string,
    userId: string,
    requireOwner = false,
  ) {
    const project = await this.prisma.engineeringProject.findFirst({
      where: {
        id: projectId,
        sectionSlug: ENGINEERING_SECTION_SLUG,
        deletedAt: null,
      },
      include: {
        members: {
          where: { userId, status: EngineeringMemberStatus.ACCEPTED },
          take: 1,
        },
      },
    });

    if (!project) {
      throw new NotFoundException('Engineering project not found');
    }

    const isOwner = project.ownerUserId === userId;
    const member = project.members[0] ?? null;

    if (requireOwner && !isOwner) {
      throw new ForbiddenException(
        'Only the project owner can perform this file permission action',
      );
    }

    if (!isOwner && !member) {
      throw new ForbiddenException(
        'You do not have access to this engineering project library',
      );
    }

    return { project, isOwner, member };
  }

  private canViewFile(
    file: { visibility: EngineeringFileVisibility; transactionId: string | null },
    isOwner: boolean,
    member: { transactionId: string | null } | null,
  ): boolean {
    if (isOwner) return true;
    if (!member) return false;
    if (file.visibility === EngineeringFileVisibility.OWNER_ONLY) return false;
    if (file.visibility === EngineeringFileVisibility.PROJECT_MEMBERS) {
      return true;
    }
    return (
      file.visibility === EngineeringFileVisibility.SPECIFIC_TRANSACTION &&
      file.transactionId !== null &&
      member.transactionId === file.transactionId
    );
  }

  async listProjectFiles(
    userId: string,
    projectId: string,
    query: ListProjectFilesQueryDto,
  ) {
    const { isOwner, member } = await this.assertProjectAccess(
      projectId,
      userId,
      false,
    );

    const page = query.page ?? 1;
    const limit = Math.min(query.limit ?? 20, 50);
    const skip = (page - 1) * limit;
    const search = query.search?.trim();

    const visibilityFilter = isOwner
      ? {}
      : {
          OR: [
            { visibility: EngineeringFileVisibility.PROJECT_MEMBERS },
            ...(member?.transactionId
              ? [
                  {
                    visibility: EngineeringFileVisibility.SPECIFIC_TRANSACTION,
                    transactionId: member.transactionId,
                  },
                ]
              : []),
          ],
        };

    const where: any = {
      projectId,
      deletedAt: null,
      ...(query.category ? { category: query.category } : {}),
      ...(search
        ? { title: { contains: search, mode: 'insensitive' as const } }
        : {}),
      ...visibilityFilter,
    };

    const [items, total] = await Promise.all([
      this.prisma.engineeringProjectFile.findMany({
        where,
        orderBy: { updatedAt: 'desc' },
        skip,
        take: limit,
        include: {
          versions: {
            orderBy: { versionNumber: 'desc' },
            take: 1,
            select: {
              id: true,
              versionNumber: true,
              mimeType: true,
              sizeBytes: true,
              changeNote: true,
              createdAt: true,
            },
          },
        },
      }),
      this.prisma.engineeringProjectFile.count({ where }),
    ]);

    return {
      projectId,
      items: items.map((f) => ({
        id: f.id,
        projectId: f.projectId,
        milestoneId: f.milestoneId,
        transactionId: f.transactionId,
        category: f.category,
        title: f.title,
        currentVersionNumber: f.currentVersionNumber,
        visibility: f.visibility,
        latestVersion: f.versions[0] ?? null,
        createdAt: f.createdAt,
        updatedAt: f.updatedAt,
      })),
      meta: { page, limit, total, hasMore: skip + items.length < total },
    };
  }

  async createProjectFile(
    userId: string,
    projectId: string,
    dto: CreateProjectFileDto,
  ) {
    await this.assertProjectAccess(projectId, userId, false);
    this.validateFileMime(dto.mimeType);

    return this.prisma.$transaction(async (tx) => {
      const file = await tx.engineeringProjectFile.create({
        data: {
          projectId,
          milestoneId: dto.milestoneId ?? null,
          transactionId: dto.transactionId ?? null,
          uploadedByUserId: userId,
          category: dto.category,
          title: dto.title.trim(),
          currentVersionNumber: 1,
          visibility: dto.visibility,
        },
      });

      const version = await tx.engineeringProjectFileVersion.create({
        data: {
          fileId: file.id,
          versionNumber: 1,
          storageKey: dto.storageKey.trim(),
          mimeType: dto.mimeType.trim(),
          sizeBytes: dto.sizeBytes,
          uploadedByUserId: userId,
          changeNote: dto.changeNote?.trim() || null,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'user',
          actorId: userId,
          action: 'ENGINEERING_PROJECT_FILE_CREATED',
          targetEntity: 'engineering_project_files',
          targetId: file.id,
          diffPayload: {
            projectId,
            category: dto.category,
            visibility: dto.visibility,
            versionNumber: 1,
          },
        },
      });

      return { ...file, latestVersion: version };
    });
  }

  async addFileVersion(
    userId: string,
    projectId: string,
    fileId: string,
    dto: AddFileVersionDto,
  ) {
    const { isOwner, member } = await this.assertProjectAccess(
      projectId,
      userId,
      false,
    );
    this.validateFileMime(dto.mimeType);

    return this.prisma.$transaction(async (tx) => {
      const file = await tx.engineeringProjectFile.findFirst({
        where: { id: fileId, projectId, deletedAt: null },
      });

      if (!file) {
        throw new NotFoundException('Engineering project file not found');
      }

      if (!this.canViewFile(file, isOwner, member)) {
        throw new ForbiddenException(
          'You do not have permission to upload a new version of this file',
        );
      }

      const nextVersion = file.currentVersionNumber + 1;
      const version = await tx.engineeringProjectFileVersion.create({
        data: {
          fileId,
          versionNumber: nextVersion,
          storageKey: dto.storageKey.trim(),
          mimeType: dto.mimeType.trim(),
          sizeBytes: dto.sizeBytes,
          uploadedByUserId: userId,
          changeNote: dto.changeNote?.trim() || null,
        },
      });

      const updated = await tx.engineeringProjectFile.update({
        where: { id: fileId },
        data: { currentVersionNumber: nextVersion },
      });

      return { ...updated, latestVersion: version };
    });
  }

  async updateFileVisibility(
    userId: string,
    projectId: string,
    fileId: string,
    dto: UpdateFileVisibilityDto,
  ) {
    await this.assertProjectAccess(projectId, userId, true);

    const file = await this.prisma.engineeringProjectFile.findFirst({
      where: { id: fileId, projectId, deletedAt: null },
    });

    if (!file) {
      throw new NotFoundException('Engineering project file not found');
    }

    return this.prisma.engineeringProjectFile.update({
      where: { id: fileId },
      data: { visibility: dto.visibility },
    });
  }

  async authorizeFileDownload(
    userId: string,
    projectId: string,
    fileId: string,
  ) {
    const { isOwner, member } = await this.assertProjectAccess(
      projectId,
      userId,
      false,
    );

    const file = await this.prisma.engineeringProjectFile.findFirst({
      where: { id: fileId, projectId, deletedAt: null },
      include: {
        versions: { orderBy: { versionNumber: 'desc' }, take: 1 },
      },
    });

    if (!file || file.versions.length === 0) {
      throw new NotFoundException('Engineering project file not found');
    }

    if (!this.canViewFile(file, isOwner, member)) {
      throw new ForbiddenException(
        'You are not authorized to download this private project file',
      );
    }

    const latest = file.versions[0];
    await this.prisma.auditLog.create({
      data: {
        actorType: 'user',
        actorId: userId,
        action: 'ENGINEERING_PROJECT_FILE_DOWNLOAD_AUTHORIZED',
        targetEntity: 'engineering_project_files',
        targetId: file.id,
        diffPayload: { projectId, versionNumber: latest.versionNumber },
      },
    });

    return {
      fileId: file.id,
      versionNumber: latest.versionNumber,
      mimeType: latest.mimeType,
      sizeBytes: latest.sizeBytes,
      storageKey: latest.storageKey,
      expiresInSeconds: 300,
    };
  }
}
