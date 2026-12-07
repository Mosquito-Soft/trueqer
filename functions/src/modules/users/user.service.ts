import crypto from 'crypto';
import { PoolConnection } from 'mysql2/promise';
import { executeQuery, withTransaction } from '../../config/database.js';
import {
  AppError,
  MyProfileResponse,
  PaginatedResponse,
  ProficiencyLevel,
  PublicProfileResponse,
  SkillItem,
  SkillType,
} from '../../types/index.js';
import {
  calculateDistanceKm,
  computeH3Index,
  getH3SearchRing,
  truncateCoordinate,
} from '../../utils/geo.js';

export interface UserSkillInput {
  skill_id: string;
  proficiency_level?: ProficiencyLevel;
}

export interface UpdateMyProfileInput {
  display_name?: string;
  bio?: string | null;
  avatar_url?: string | null;
  is_available?: boolean;
  zone_name?: string | null;
  latitude?: number;
  longitude?: number;
  offered_skills?: UserSkillInput[];
  desired_skills?: UserSkillInput[];
}

interface GroupedUserSkills {
  offered: SkillItem[];
  desired: SkillItem[];
}

export class UserService {
  /**
   * Batch-loads offered and desired skills for one or more users.
   */
  private async fetchUserSkillsByUserIds(
    userIds: string[],
    conn?: PoolConnection
  ): Promise<Map<string, GroupedUserSkills>> {
    const grouped = new Map<string, GroupedUserSkills>();
    for (const id of userIds) {
      grouped.set(id, { offered: [], desired: [] });
    }
    if (userIds.length === 0) {
      return grouped;
    }

    const placeholders = userIds.map(() => '?').join(', ');
    const sql = `
      SELECT
        us.user_id, s.skill_id, s.name, s.category, us.skill_type, us.proficiency_level
      FROM user_skills us
      INNER JOIN skills s ON us.skill_id = s.skill_id
      WHERE us.user_id IN (${placeholders})
      ORDER BY s.name ASC
    `;

    const rows: any[] = conn
      ? ((await conn.execute(sql, userIds))[0] as any[])
      : await executeQuery(sql, userIds);

    for (const row of rows) {
      const bucket = grouped.get(row.user_id);
      if (!bucket) continue;

      const item: SkillItem = {
        skill_id: row.skill_id,
        name: row.name,
        category: row.category,
        proficiency_level: row.proficiency_level,
      };
      if (row.skill_type === 'OFFERED') {
        bucket.offered.push(item);
      } else {
        bucket.desired.push(item);
      }
    }

    return grouped;
  }

  /**
   * Validates that all supplied skill IDs exist and replaces a user's skill list for one type.
   */
  private async replaceUserSkills(
    conn: PoolConnection,
    userId: string,
    skillType: SkillType,
    items: UserSkillInput[]
  ): Promise<void> {
    const uniqueBySkillId = new Map<string, ProficiencyLevel>();
    for (const item of items) {
      uniqueBySkillId.set(item.skill_id, item.proficiency_level || 'INTERMEDIATE');
    }

    const skillIds = Array.from(uniqueBySkillId.keys());
    if (skillIds.length > 0) {
      const placeholders = skillIds.map(() => '?').join(', ');
      const [foundRows]: any = await conn.execute(
        `SELECT skill_id FROM skills WHERE skill_id IN (${placeholders})`,
        skillIds
      );
      const foundSet = new Set(foundRows.map((r: any) => r.skill_id));
      const missing = skillIds.filter((id) => !foundSet.has(id));
      if (missing.length > 0) {
        throw new AppError({
          code: 'INVALID_SKILL_ID',
          message: `One or more skill_id values do not exist in catalog: ${missing.join(', ')}`,
          statusCode: 422,
          details: { missing_skill_ids: missing },
        });
      }
    }

    await conn.execute(
      'DELETE FROM user_skills WHERE user_id = ? AND skill_type = ?',
      [userId, skillType]
    );

    for (const [skillId, proficiency] of uniqueBySkillId.entries()) {
      await conn.execute(
        `INSERT INTO user_skills (user_skill_id, user_id, skill_id, skill_type, proficiency_level)
         VALUES (?, ?, ?, ?, ?)`,
        [crypto.randomUUID(), userId, skillId, skillType, proficiency]
      );
    }
  }

  /**
   * Retrieves public profile strictly filtering out sensitive PII (emails, exact coordinates).
   */
  public async getPublicProfile(
    userId: string,
    requesterLat?: number,
    requesterLng?: number
  ): Promise<PublicProfileResponse> {
    const userSql = `
      SELECT 
        user_id, display_name, avatar_url, bio, is_available,
        average_rating, total_swaps, total_reviews, punctuality_score,
        fuzzy_lat, fuzzy_lng, zone_name, created_at
      FROM users
      WHERE user_id = ?
      LIMIT 1
    `;
    const users: any[] = await executeQuery(userSql, [userId]);

    if (!users || users.length === 0) {
      throw new AppError({
        code: 'USER_NOT_FOUND',
        message: `User with identifier '${userId}' does not exist.`,
        statusCode: 404,
      });
    }

    const user = users[0];

    let distanceKm: number | null = null;
    if (
      requesterLat !== undefined &&
      requesterLng !== undefined &&
      user.fuzzy_lat !== null &&
      user.fuzzy_lng !== null
    ) {
      distanceKm = calculateDistanceKm(
        requesterLat,
        requesterLng,
        Number(user.fuzzy_lat),
        Number(user.fuzzy_lng)
      );
    }

    const skillsMap = await this.fetchUserSkillsByUserIds([userId]);
    const userSkills = skillsMap.get(userId) || { offered: [], desired: [] };

    return {
      user_id: user.user_id,
      basic_info: {
        display_name: user.display_name,
        avatar_url: user.avatar_url,
        bio: user.bio,
      },
      location: {
        zone_name: user.zone_name || 'Neighborhood area',
        distance_km: distanceKm,
      },
      reputation: {
        average_score: Number(user.average_rating) || 0,
        total_reviews: Number(user.total_reviews) || 0,
        punctuality_score: Number(user.punctuality_score) || 0,
      },
      skills: userSkills,
      availability_status: user.is_available ? 'AVAILABLE' : 'UNAVAILABLE',
      metadata: {
        joined_at: new Date(user.created_at).toISOString(),
      },
    };
  }

  /**
   * Retrieves the authenticated user's own profile including fuzzy location and skill sets.
   */
  public async getMyProfile(userId: string, conn?: PoolConnection): Promise<MyProfileResponse> {
    const userSql = `
      SELECT 
        user_id, display_name, avatar_url, bio, is_available,
        average_rating, total_swaps, total_reviews, punctuality_score,
        fuzzy_lat, fuzzy_lng, h3_index, zone_name, created_at
      FROM users
      WHERE user_id = ?
      LIMIT 1
    `;
    const users: any[] = conn
      ? ((await conn.execute(userSql, [userId]))[0] as any[])
      : await executeQuery(userSql, [userId]);

    if (!users || users.length === 0) {
      throw new AppError({
        code: 'USER_NOT_FOUND',
        message: 'Authenticated user profile does not exist.',
        statusCode: 404,
      });
    }

    const user = users[0];
    const skillsMap = await this.fetchUserSkillsByUserIds([userId], conn);
    const userSkills = skillsMap.get(userId) || { offered: [], desired: [] };

    return {
      user_id: user.user_id,
      basic_info: {
        display_name: user.display_name,
        avatar_url: user.avatar_url,
        bio: user.bio,
      },
      location: {
        zone_name: user.zone_name || 'Neighborhood area',
        distance_km: null,
        fuzzy_lat: user.fuzzy_lat !== null ? Number(user.fuzzy_lat) : null,
        fuzzy_lng: user.fuzzy_lng !== null ? Number(user.fuzzy_lng) : null,
        h3_index: user.h3_index || null,
      },
      reputation: {
        average_score: Number(user.average_rating) || 0,
        total_reviews: Number(user.total_reviews) || 0,
        total_swaps: Number(user.total_swaps) || 0,
        punctuality_score: Number(user.punctuality_score) || 0,
      },
      skills: userSkills,
      availability_status: user.is_available ? 'AVAILABLE' : 'UNAVAILABLE',
      metadata: {
        joined_at: new Date(user.created_at).toISOString(),
      },
    };
  }

  /**
   * Updates authenticated user's profile, privacy-truncated location, and offered/desired skills.
   */
  public async updateMyProfile(
    userId: string,
    input: UpdateMyProfileInput
  ): Promise<MyProfileResponse> {
    return await withTransaction(async (conn) => {
      const [existing]: any = await conn.execute(
        'SELECT user_id FROM users WHERE user_id = ? FOR UPDATE',
        [userId]
      );
      if (!existing || existing.length === 0) {
        throw new AppError({
          code: 'USER_NOT_FOUND',
          message: 'Authenticated user profile does not exist.',
          statusCode: 404,
        });
      }

      const updates: string[] = [];
      const params: any[] = [];

      if (input.display_name !== undefined) {
        updates.push('display_name = ?');
        params.push(input.display_name);
      }
      if (input.bio !== undefined) {
        updates.push('bio = ?');
        params.push(input.bio);
      }
      if (input.avatar_url !== undefined) {
        updates.push('avatar_url = ?');
        params.push(input.avatar_url);
      }
      if (input.is_available !== undefined) {
        updates.push('is_available = ?');
        params.push(input.is_available);
      }
      if (input.zone_name !== undefined) {
        updates.push('zone_name = ?');
        params.push(input.zone_name);
      }
      if (input.latitude !== undefined && input.longitude !== undefined) {
        // [REQ-06] Never persist exact coordinates; truncate to ~1.1km & compute H3 index
        updates.push('fuzzy_lat = ?', 'fuzzy_lng = ?', 'h3_index = ?');
        params.push(
          truncateCoordinate(input.latitude),
          truncateCoordinate(input.longitude),
          computeH3Index(input.latitude, input.longitude)
        );
      }

      if (updates.length > 0) {
        params.push(userId);
        await conn.execute(
          `UPDATE users SET ${updates.join(', ')} WHERE user_id = ?`,
          params
        );
      }

      if (input.offered_skills !== undefined) {
        await this.replaceUserSkills(conn, userId, 'OFFERED', input.offered_skills);
      }
      if (input.desired_skills !== undefined) {
        await this.replaceUserSkills(conn, userId, 'DESIRED', input.desired_skills);
      }

      return await this.getMyProfile(userId, conn);
    });
  }

  /**
   * Search profiles matching filters, ordering available users first [REQ-05].
   */
  public async searchProfiles(params: {
    requesterId?: string;
    query?: string;
    category?: string;
    skillId?: string;
    h3Index?: string;
    requesterLat?: number;
    requesterLng?: number;
    page: number;
    limit: number;
  }): Promise<PaginatedResponse<any>> {
    const {
      requesterId,
      query,
      category,
      skillId,
      h3Index,
      requesterLat,
      requesterLng,
      page,
      limit,
    } = params;
    const offset = (page - 1) * limit;

    const conditions: string[] = ['1=1'];
    const sqlParams: any[] = [];

    if (requesterId) {
      conditions.push('u.user_id <> ?');
      sqlParams.push(requesterId);
    }

    if (query) {
      conditions.push('(u.display_name LIKE ? OR u.bio LIKE ?)');
      sqlParams.push(`%${query}%`, `%${query}%`);
    }

    if (h3Index) {
      const h3Ring = getH3SearchRing(h3Index, 1);
      const placeholders = h3Ring.map(() => '?').join(', ');
      conditions.push(`u.h3_index IN (${placeholders})`);
      sqlParams.push(...h3Ring);
    }

    if (skillId) {
      conditions.push(`
        EXISTS (
          SELECT 1 FROM user_skills us 
          WHERE us.user_id = u.user_id 
            AND us.skill_id = ? 
            AND us.skill_type = 'OFFERED'
        )
      `);
      sqlParams.push(skillId);
    } else if (category) {
      conditions.push(`
        EXISTS (
          SELECT 1 FROM user_skills us 
          JOIN skills s ON us.skill_id = s.skill_id
          WHERE us.user_id = u.user_id 
            AND s.category = ? 
            AND us.skill_type = 'OFFERED'
        )
      `);
      sqlParams.push(category);
    }

    const whereClause = conditions.join(' AND ');

    const countSql = `SELECT COUNT(*) AS total FROM users u WHERE ${whereClause}`;
    const countRows: any[] = await executeQuery(countSql, sqlParams);
    const total = countRows[0]?.total || 0;

    const dataSql = `
      SELECT 
        u.user_id, u.display_name, u.avatar_url, u.bio, u.zone_name,
        u.fuzzy_lat, u.fuzzy_lng, u.is_available, u.average_rating, u.total_reviews
      FROM users u
      WHERE ${whereClause}
      ORDER BY u.is_available DESC, u.average_rating DESC, u.created_at DESC
      LIMIT ? OFFSET ?
    `;
    const rows: any[] = await executeQuery(dataSql, [...sqlParams, limit, offset]);

    const userIds = rows.map((u) => u.user_id);
    const skillsMap = await this.fetchUserSkillsByUserIds(userIds);

    const results = rows.map((u) => {
      const skills = skillsMap.get(u.user_id) || { offered: [], desired: [] };
      let distanceKm: number | null = null;
      if (
        requesterLat !== undefined &&
        requesterLng !== undefined &&
        u.fuzzy_lat !== null &&
        u.fuzzy_lng !== null
      ) {
        distanceKm = calculateDistanceKm(
          requesterLat,
          requesterLng,
          Number(u.fuzzy_lat),
          Number(u.fuzzy_lng)
        );
      }

      return {
        user_id: u.user_id,
        display_name: u.display_name,
        avatar_url: u.avatar_url,
        bio: u.bio,
        zone_name: u.zone_name,
        distance_km: distanceKm,
        availability_status: u.is_available ? 'AVAILABLE' : 'UNAVAILABLE',
        reputation: {
          average_score: Number(u.average_rating) || 0,
          total_reviews: Number(u.total_reviews) || 0,
        },
        offered_skills: skills.offered,
        desired_skills: skills.desired,
      };
    });

    return {
      data: results,
      pagination: {
        page,
        limit,
        total,
        total_pages: Math.ceil(total / limit) || 1,
      },
    };
  }

  /**
   * GDPR Right to Erasure [REQ-03]: Executes immediate physical cascade purge in ACID transaction.
   */
  public async deleteUser(userId: string): Promise<void> {
    await withTransaction(async (conn) => {
      // Deleting user cascades to user_skills, swaps, messages, and reviews via FK ON DELETE CASCADE
      const [res]: any = await conn.execute('DELETE FROM users WHERE user_id = ?', [userId]);
      if (res.affectedRows === 0) {
        throw new AppError({
          code: 'USER_NOT_FOUND',
          message: 'User account not found for deletion.',
          statusCode: 404,
        });
      }
    });
  }
}

export const userService = new UserService();
