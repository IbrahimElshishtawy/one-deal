import { PrismaService } from '../database/prisma.service';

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
  const result = new Set<string>([rootId, ...directChildIds]);

  if (typeof prisma?.category?.findMany !== 'function') {
    return Array.from(result);
  }

  const all = await prisma.category.findMany({
    where: { isActive: true },
    select: { id: true, parentId: true },
  });

  if (!Array.isArray(all) || all.length === 0) {
    return Array.from(result);
  }

  const byParent = new Map<string, string[]>();
  for (const row of all) {
    if (row.parentId) {
      const list = byParent.get(row.parentId) ?? [];
      list.push(row.id);
      byParent.set(row.parentId, list);
    }
  }

  const queue = Array.from(result);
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
