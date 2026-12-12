import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ActivityType, Prisma, ResourceType, Role } from '@prisma/client';
import { ActivityService } from '../activity/activity.service';
import { AuthUser } from '../common/auth/current-user.decorator';
import { PrismaService } from '../prisma/prisma.service';
import { StorageService } from '../storage/storage.service';
import { CreateResourceDto } from './dto/create-resource.dto';
import { UpdateResourceDto } from './dto/update-resource.dto';

export interface ResourceFilter {
  subjectId?: number;
  topicId?: number;
  type?: ResourceType;
  search?: string;
  mine: boolean;
}

@Injectable()
export class ResourcesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
    private readonly activity: ActivityService,
  ) {}

  private readonly include = {
    subject: { select: { id: true, code: true, name: true } },
    topic: { select: { id: true, title: true } },
    teacher: { select: { id: true, fullName: true } },
  } satisfies Prisma.ResourceInclude;

  /**
   * Access rules:
   *  - students see published resources only
   *  - teachers see published resources plus their own drafts
   *  - admins see everything
   */
  private canSee(
    r: { isPublished: boolean; teacherId: number },
    user: AuthUser,
  ) {
    if (user.role === Role.ADMIN) return true;
    if (user.role === Role.TEACHER) return r.isPublished || r.teacherId === user.id;
    return r.isPublished;
  }

  private async visibleOrFail(id: number, user: AuthUser) {
    const resource = await this.prisma.resource.findUnique({
      where: { id },
      include: this.include,
    });
    if (!resource || !this.canSee(resource, user))
      throw new NotFoundException(`Resource ${id} not found`);
    return resource;
  }

  private async ownedOrFail(id: number, user: AuthUser) {
    const resource = await this.visibleOrFail(id, user);
    if (user.role === Role.TEACHER && resource.teacherId !== user.id)
      throw new ForbiddenException('You can only change your own resources');
    return resource;
  }

  private async checkSubjectAndTopic(subjectId: number, topicId?: number | null) {
    const subject = await this.prisma.subject.findUnique({ where: { id: subjectId } });
    if (!subject) throw new BadRequestException('Subject does not exist');
    if (topicId) {
      const topic = await this.prisma.topic.findUnique({ where: { id: topicId } });
      if (!topic || topic.subjectId !== subjectId)
        throw new BadRequestException('Topic must belong to the selected subject');
    }
  }

  async create(dto: CreateResourceDto, user: AuthUser) {
    await this.checkSubjectAndTopic(dto.subjectId, dto.topicId);
    // Upload step 3: the file must really be in R2 and obey the resource rules.
    const file = await this.storage.verifyUpload('resource', dto.storageKey);
    return this.prisma.resource.create({
      data: {
        ...dto,
        teacherId: user.id,
        mimeType: file.mimeType,
        sizeBytes: file.sizeBytes,
      },
      include: this.include,
    });
  }

  async findAll(user: AuthUser, f: ResourceFilter) {
    const and: Prisma.ResourceWhereInput[] = [];
    if (user.role === Role.STUDENT) and.push({ isPublished: true });
    if (user.role === Role.TEACHER)
      and.push(
        f.mine ? { teacherId: user.id } : { OR: [{ isPublished: true }, { teacherId: user.id }] },
      );
    if (f.subjectId) and.push({ subjectId: f.subjectId });
    if (f.topicId) and.push({ topicId: f.topicId });
    if (f.type) and.push({ type: f.type });
    if (f.search)
      and.push({
        OR: [
          { title: { contains: f.search, mode: 'insensitive' } },
          { description: { contains: f.search, mode: 'insensitive' } },
        ],
      });

    const rows = await this.prisma.resource.findMany({
      where: { AND: and },
      include: {
        ...this.include,
        bookmarks: { where: { userId: user.id }, select: { userId: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
    return rows.map(({ bookmarks, ...r }) => ({ ...r, isBookmarked: bookmarks.length > 0 }));
  }

  async findOne(id: number, user: AuthUser) {
    const resource = await this.visibleOrFail(id, user);
    const bookmark = await this.prisma.resourceBookmark.findUnique({
      where: { userId_resourceId: { userId: user.id, resourceId: id } },
    });
    return { ...resource, isBookmarked: Boolean(bookmark) };
  }

  async update(id: number, dto: UpdateResourceDto, user: AuthUser) {
    const existing = await this.ownedOrFail(id, user);
    if (dto.subjectId !== undefined || dto.topicId !== undefined) {
      await this.checkSubjectAndTopic(
        dto.subjectId ?? existing.subjectId,
        dto.topicId ?? (dto.subjectId ? null : existing.topicId),
      );
    }
    return this.prisma.resource.update({
      where: { id },
      // A new subject without a topic clears the old topic, which belonged to the old subject.
      data: { ...dto, ...(dto.subjectId && dto.topicId === undefined ? { topicId: null } : {}) },
      include: this.include,
    });
  }

  async remove(id: number, user: AuthUser) {
    const resource = await this.ownedOrFail(id, user);
    // Delete the row first: if that fails the file is still there and nothing is broken.
    await this.prisma.resource.delete({ where: { id } });
    await this.storage.delete(resource.storageKey);
    return { deleted: true, id };
  }

  /** Short-lived private link. download=true adds an attachment header with the real file name. */
  async fileUrl(id: number, user: AuthUser, download: boolean) {
    const resource = await this.visibleOrFail(id, user);
    if (download && !resource.isDownloadable)
      throw new ForbiddenException('This resource is view-only and cannot be downloaded');
    if (user.role === Role.STUDENT)
      await this.activity.log(
        user.id,
        download ? ActivityType.RESOURCE_DOWNLOAD : ActivityType.RESOURCE_VIEW,
        id,
        resource.title,
      );
    return this.storage.getDownloadUrl(
      resource.storageKey,
      download ? resource.fileName : undefined,
    );
  }

  async bookmark(id: number, user: AuthUser) {
    await this.visibleOrFail(id, user);
    await this.prisma.resourceBookmark.upsert({
      where: { userId_resourceId: { userId: user.id, resourceId: id } },
      create: { userId: user.id, resourceId: id },
      update: {},
    });
    return { resourceId: id, bookmarked: true };
  }

  async unbookmark(id: number, user: AuthUser) {
    // deleteMany doesn't throw if the bookmark was already gone, so the call is safe to repeat.
    await this.prisma.resourceBookmark.deleteMany({ where: { userId: user.id, resourceId: id } });
    return { resourceId: id, bookmarked: false };
  }

  async myBookmarks(user: AuthUser) {
    const rows = await this.prisma.resourceBookmark.findMany({
      where: { userId: user.id, resource: { isPublished: true } },
      include: { resource: { include: this.include } },
      orderBy: { createdAt: 'desc' },
    });
    return rows.map((b) => ({ ...b.resource, isBookmarked: true, bookmarkedAt: b.createdAt }));
  }
}