import { executeQuery } from '../../config/database.js';
import { SkillCatalogItem } from '../../types/index.js';

export class SkillService {
  /**
   * Lists the standardized skill catalog with optional category or keyword filter.
   */
  public async listSkills(params: {
    category?: string;
    query?: string;
  }): Promise<SkillCatalogItem[]> {
    const conditions: string[] = ['1=1'];
    const sqlParams: any[] = [];

    if (params.category) {
      conditions.push('category = ?');
      sqlParams.push(params.category);
    }

    if (params.query) {
      conditions.push('(name LIKE ? OR description LIKE ?)');
      sqlParams.push(`%${params.query}%`, `%${params.query}%`);
    }

    const sql = `
      SELECT skill_id, name, category, description
      FROM skills
      WHERE ${conditions.join(' AND ')}
      ORDER BY category ASC, name ASC
    `;

    const rows: any[] = await executeQuery(sql, sqlParams);
    return rows.map((row) => ({
      skill_id: row.skill_id,
      name: row.name,
      category: row.category,
      description: row.description ?? null,
    }));
  }
}

export const skillService = new SkillService();
