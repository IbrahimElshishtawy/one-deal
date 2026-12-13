import { PrismaService } from '../database/prisma.service';

interface CategoryHierarchyRow {
  id: string;
  parentId: string | null;
}

/**
 * Resolves a category ID together with ALL its recursive active descendant IDs
 * (depth 1, 2, 3, ...). Falls back gracefully to `[rootId, ...directChildIds]`
 * if called with a lightweight mock PrismaService in unit tests.
 */
export async function resolveCategoryDescendantIds(
  prisma: PrismaService,
  rootId: string,
  directChildIds: string[] = [],
): Promise<string[]> {
  const roots = [rootId, ...directChildIds];
  const result = new Set<string>(roots);

  const descendants = await fetchCategoryDescendantIds(prisma, roots);
  for (const id of descendants) {
    result.add(id);
  }

  return Array.from(result);
}

/**
 * Fetches all descendant category ids for the given root ids using a
 * recursive CTE (children traversal over active categories).
 * Falls back to loading the full category table and doing an in-memory BFS
 * when `$queryRaw` is unavailable (e.g. lightweight mock PrismaService in unit tests).
 */
export async function fetchCategoryDescendantIds(
  prisma: PrismaService,
  roots: string[],
  options?: { notArchived?: boolean },
): Promise<string[]> {
  if (typeof (prisma as unknown as { $queryRaw?: unknown })?.$queryRaw !== 'function') {
    return descendantsFromRows(await loadCategoryRows(prisma, options?.notArchived ?? false), roots);
  }

  try {
    const archivedFilter = options?.notArchived ? 'AND "archivedAt" IS NULL' : '';
    const rootsList = roots.map((r) => `'${r}'`).join(', ');
    const sql = `
      WITH RECURSIVE descendants(id) AS (
        SELECT id FROM "Category" WHERE id IN (${rootsList}) AND "isActive" = true ${archivedFilter}
        UNION
        SELECT c.id FROM "Category" c JOIN descendants d ON c."parentId" = d.id WHERE c."isActive" = true ${archivedFilter}
      )
      SELECT id FROM descendants`;
    const rows = await (prisma as unknown as {
      $queryRaw: (query: string) => Promise<Array<{ id: string }>>;
    }).$queryRaw(sql);
    return rows.map((r) => r.id);
  } catch {
    return descendantsFromRows(await loadCategoryRows(prisma, options?.notArchived ?? false), roots);
  }
}

async function loadCategoryRows(
  prisma: PrismaService,
  notArchived: boolean,
): Promise<CategoryHierarchyRow[]> {
  if (notArchived) {
    return prisma.category.findMany({
      where: { isActive: true, archivedAt: null },
      select: { id: true, parentId: true },
    });
  }
  return prisma.category.findMany({
    where: { isActive: true },
    select: { id: true, parentId: true },
  });
}

function descendantsFromRows(
  rows: CategoryHierarchyRow[],
  roots: string[],
): string[] {
  const byParent = new Map<string, string[]>();
  for (const row of rows) {
    if (row.parentId) {
      const list = byParent.get(row.parentId) ?? [];
      list.push(row.id);
      byParent.set(row.parentId, list);
    }
  }

  const result = new Set<string>();
  const queue: string[] = [];
  for (const root of roots) {
    if (!result.has(root)) {
      result.add(root);
      queue.push(root);
    }
  }
  while (queue.length > 0) {
    const current = queue.shift()!;
    for (const childId of byParent.get(current) ?? []) {
      if (!result.has(childId)) {
        result.add(childId);
        queue.push(childId);
      }
    }
  }
  return Array.from(result);
}
