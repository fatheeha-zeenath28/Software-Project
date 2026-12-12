import {
  BadRequestException, ConflictException, ForbiddenException, Injectable, NotFoundException,
} from '@nestjs/common';
import { ActivityType, Medium, PaperPart, PaperType, Prisma, Role } from '@prisma/client';
import { AuthUser } from '../common/auth/current-user.decorator';
import { PrismaService } from '../prisma/prisma.service';
import { StorageService } from '../storage/storage.service';
import { ActivityService } from '../activity/activity.service';
import { CreatePastPaperDto } from './dto/create-past-paper.dto';
import { UpdatePastPaperDto } from './dto/update-past-paper.dto';

const include = {
  subject: { select: { id: true, code: true, name: true } },
  topics: { include: { topic: { select: { id: true, title: true } } } },
} satisfies Prisma.PastPaperInclude;

type PaperWithRelations = Prisma.PastPaperGetPayload<{ include: typeof include }>;

export interface PastPaperFilter {
  subjectId?: number;
  year?: number;
  paperType?: PaperType;
  topicId?: number;
  search?: string;
}

@Injectable()
export class PastPapersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
    private readonly activity: ActivityService,
  ) {}

  /** Never send R2 keys to the apps; only say whether a marking scheme exists. */
  private toView(p: PaperWithRelations) {
    const { paperKey, schemeKey, topics, ...rest } = p;
    return { ...rest, hasScheme: !!schemeKey, topics: topics.map((t) => t.topic) };
  }

  private async checkSubjectAndTopics(subjectId: number, topicIds: number[] = []) {
    const subject = await this.prisma.subject.findUnique({ where: { id: subjectId } });
    if (!subject) throw new BadRequestException(`Subject ${subjectId} does not exist`);
    if (topicIds.length) {
      const found = await this.prisma.topic.count({ where: { id: { in: topicIds }, subjectId } });
      if (found !== new Set(topicIds).size) {
        throw new BadRequestException('Some topics do not exist or belong to another subject');
      }
    }
  }

  private async checkDuplicate(
    key: { subjectId: number; year: number; paperType: PaperType; paperPart: PaperPart; medium: Medium },
    exceptId?: number,
  ) {
    const dup = await this.prisma.pastPaper.findFirst({
      where: { ...key, ...(exceptId ? { NOT: { id: exceptId } } : {}) },
    });
    if (dup) {
      throw new ConflictException(
        `A ${key.year} ${key.paperType} (${key.paperPart}, ${key.medium}) already exists: "${dup.title}"`,
      );
    }
  }

  private async rawOrFail(id: number, user: AuthUser) {
    const p = await this.prisma.pastPaper.findUnique({ where: { id }, include });
    if (!p || (user.role !== Role.ADMIN && !p.isPublished)) {
      throw new NotFoundException(`Past paper ${id} not found`);
    }
    return p;
  }

  async create(dto: CreatePastPaperDto) {
    const paperType = dto.paperType ?? PaperType.PAST_PAPER;
    const paperPart = dto.paperPart ?? PaperPart.FULL;
    const medium = dto.medium ?? Medium.SINHALA;
    const topicIds = [...new Set(dto.topicIds ?? [])];

    await this.checkSubjectAndTopics(dto.subjectId, topicIds);
    await this.checkDuplicate({ subjectId: dto.subjectId, year: dto.year, paperType, paperPart, medium });

    const paper = await this.storage.verifyUpload('past-paper', dto.paperKey);
    const scheme = dto.schemeKey ? await this.storage.verifyUpload('marking-scheme', dto.schemeKey) : null;

    const created = await this.prisma.pastPaper.create({
      data: {
        subjectId: dto.subjectId,
        title: dto.title,
        year: dto.year,
        paperType,
        paperPart,
        medium,
        paperKey: dto.paperKey,
        paperSizeBytes: paper.sizeBytes,
        schemeKey: dto.schemeKey ?? null,
        schemeSizeBytes: scheme?.sizeBytes ?? null,
        isDownloadable: dto.isDownloadable ?? true,
        isPublished: dto.isPublished ?? true,
        topics: { create: topicIds.map((topicId) => ({ topicId })) },
      },
      include,
    });
    return this.toView(created);
  }

  async findAll(f: PastPaperFilter, user: AuthUser) {
    const papers = await this.prisma.pastPaper.findMany({
      where: {
        ...(f.subjectId ? { subjectId: f.subjectId } : {}),
        ...(f.year ? { year: f.year } : {}),
        ...(f.paperType ? { paperType: f.paperType } : {}),
        ...(f.topicId ? { topics: { some: { topicId: f.topicId } } } : {}),
        ...(f.search ? { title: { contains: f.search, mode: 'insensitive' as const } } : {}),
        ...(user.role !== Role.ADMIN ? { isPublished: true } : {}),
      },
      include,
      orderBy: [{ year: 'desc' }, { paperPart: 'asc' }, { id: 'desc' }],
    });
    return papers.map((p) => this.toView(p));
  }

  async years(user: AuthUser) {
    const rows = await this.prisma.pastPaper.findMany({
      where: user.role !== Role.ADMIN ? { isPublished: true } : {},
      select: { year: true },
      distinct: ['year'],
      orderBy: { year: 'desc' },
    });
    return rows.map((r) => r.year);
  }

  async findOne(id: number, user: AuthUser) {
    return this.toView(await this.rawOrFail(id, user));
  }

  async update(id: number, dto: UpdatePastPaperDto) {
    const old = await this.prisma.pastPaper.findUnique({ where: { id } });
    if (!old) throw new NotFoundException(`Past paper ${id} not found`);

    const subjectId = dto.subjectId ?? old.subjectId;
    const topicIds = dto.topicIds ? [...new Set(dto.topicIds)] : undefined;
    if (dto.subjectId !== undefined || topicIds) await this.checkSubjectAndTopics(subjectId, topicIds);

    await this.checkDuplicate(
      {
        subjectId,
        year: dto.year ?? old.year,
        paperType: dto.paperType ?? old.paperType,
        paperPart: dto.paperPart ?? old.paperPart,
        medium: dto.medium ?? old.medium,
      },
      id,
    );

    const data: Prisma.PastPaperUncheckedUpdateInput = {
      subjectId,
      title: dto.title,
      year: dto.year,
      paperType: dto.paperType,
      paperPart: dto.paperPart,
      medium: dto.medium,
      isDownloadable: dto.isDownloadable,
      isPublished: dto.isPublished,
    };
    const oldKeysToDelete: string[] = [];

    if (dto.paperKey && dto.paperKey !== old.paperKey) {
      const file = await this.storage.verifyUpload('past-paper', dto.paperKey);
      data.paperKey = dto.paperKey;
      data.paperSizeBytes = file.sizeBytes;
      oldKeysToDelete.push(old.paperKey);
    }
    if (dto.schemeKey === null && old.schemeKey) {
      data.schemeKey = null;
      data.schemeSizeBytes = null;
      oldKeysToDelete.push(old.schemeKey);
    } else if (dto.schemeKey && dto.schemeKey !== old.schemeKey) {
      const file = await this.storage.verifyUpload('marking-scheme', dto.schemeKey);
      data.schemeKey = dto.schemeKey;
      data.schemeSizeBytes = file.sizeBytes;
      if (old.schemeKey) oldKeysToDelete.push(old.schemeKey);
    }
    if (topicIds) {
      data.topics = { deleteMany: {}, create: topicIds.map((topicId) => ({ topicId })) };
    }

    const updated = await this.prisma.pastPaper.update({ where: { id }, data, include });
    await this.deleteFiles(oldKeysToDelete);
    return this.toView(updated);
  }

  async remove(id: number) {
    const old = await this.prisma.pastPaper.findUnique({ where: { id } });
    if (!old) throw new NotFoundException(`Past paper ${id} not found`);
    await this.prisma.pastPaper.delete({ where: { id } });
    await this.deleteFiles([old.paperKey, old.schemeKey].filter((k): k is string => !!k));
    return { deleted: true, id };
  }

  /** Private, 1-hour link to the paper or its marking scheme. Students' views are logged. */
  async fileUrl(id: number, part: 'paper' | 'scheme', download: boolean, user: AuthUser) {
    const p = await this.rawOrFail(id, user);
    const key = part === 'paper' ? p.paperKey : p.schemeKey;
    if (!key) throw new NotFoundException('This paper has no marking scheme yet');
    if (download && !p.isDownloadable && user.role !== Role.ADMIN) {
      throw new ForbiddenException('Download is turned off for this paper. Use Preview instead.');
    }

    const fileName = `${p.year}-${p.paperPart}-${part === 'paper' ? 'paper' : 'marking-scheme'}.pdf`;
    const link = await this.storage.getDownloadUrl(key, download ? fileName : undefined);

    if (user.role === Role.STUDENT) {
      await this.activity.log(
        user.id,
        download ? ActivityType.PAST_PAPER_DOWNLOAD : ActivityType.PAST_PAPER_VIEW,
        p.id,
        part === 'paper' ? p.title : `${p.title} – marking scheme`,
        { part, year: p.year },
      );
    }
    return link;
  }

  /** A missing R2 file should never stop a database change, so errors here are only logged. */
  private async deleteFiles(keys: string[]) {
    for (const key of keys) {
      try {
        await this.storage.delete(key);
      } catch (e) {
        console.warn(`Could not delete ${key} from R2:`, (e as Error).message);
      }
    }
  }
}