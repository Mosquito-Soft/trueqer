import { Response, NextFunction } from 'express';
import { z } from 'zod';
import { AuthenticatedRequest, AppError } from '../../types/index.js';
import { userService } from './user.service.js';
import { reviewService } from '../reviews/review.service.js';

const UserSkillInputSchema = z.object({
  skill_id: z.string().uuid(),
  proficiency_level: z.enum(['BEGINNER', 'INTERMEDIATE', 'ADVANCED', 'EXPERT']).optional(),
});

const UpdateMyProfileSchema = z
  .object({
    display_name: z.string().trim().min(2).max(100).optional(),
    bio: z.string().max(500).nullable().optional(),
    avatar_url: z.string().url().max(512).nullable().optional(),
    is_available: z.boolean().optional(),
    zone_name: z.string().trim().max(100).nullable().optional(),
    latitude: z.number().min(-90).max(90).optional(),
    longitude: z.number().min(-180).max(180).optional(),
    offered_skills: z.array(UserSkillInputSchema).max(20).optional(),
    desired_skills: z.array(UserSkillInputSchema).max(20).optional(),
  })
  .refine(
    (data) => (data.latitude === undefined) === (data.longitude === undefined),
    { message: 'latitude and longitude must be provided together.', path: ['latitude'] }
  );

export class UserController {
  public async getMe(req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.userId;
      if (!userId) {
        throw new AppError({
          code: 'UNAUTHORIZED',
          message: 'Authenticated user ID is missing.',
          statusCode: 401,
        });
      }

      const profile = await userService.getMyProfile(userId);
      res.status(200).json(profile);
    } catch (error) {
      next(error);
    }
  }

  public async updateMe(req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.userId;
      if (!userId) {
        throw new AppError({
          code: 'UNAUTHORIZED',
          message: 'Authenticated user ID is missing.',
          statusCode: 401,
        });
      }

      const validated = UpdateMyProfileSchema.parse(req.body);
      const updated = await userService.updateMyProfile(userId, validated);
      res.status(200).json(updated);
    } catch (error) {
      next(error);
    }
  }

  public async getPublicProfile(req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> {
    try {
      const { user_id } = req.params;
      const requesterLat = req.query.requester_lat ? Number(req.query.requester_lat) : undefined;
      const requesterLng = req.query.requester_lng ? Number(req.query.requester_lng) : undefined;

      if (!user_id) {
        throw new AppError({
          code: 'BAD_REQUEST',
          message: 'user_id route parameter is required.',
          statusCode: 400,
        });
      }

      const profile = await userService.getPublicProfile(user_id, requesterLat, requesterLng);
      res.status(200).json(profile);
    } catch (error) {
      next(error);
    }
  }

  public async getRevealedReviews(req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> {
    try {
      const { user_id } = req.params;
      const page = req.query.page ? parseInt(String(req.query.page), 10) : 1;
      const limit = req.query.limit ? parseInt(String(req.query.limit), 10) : 10;

      const reviews = await reviewService.getUserRevealedReviews(user_id, page, limit);
      res.status(200).json(reviews);
    } catch (error) {
      next(error);
    }
  }

  public async search(req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> {
    try {
      const query = req.query.query ? String(req.query.query) : undefined;
      const category = req.query.category ? String(req.query.category) : undefined;
      const skillId = req.query.skill_id ? String(req.query.skill_id) : undefined;
      const h3Index = req.query.h3_index ? String(req.query.h3_index) : undefined;
      const requesterLat = req.query.requester_lat ? Number(req.query.requester_lat) : undefined;
      const requesterLng = req.query.requester_lng ? Number(req.query.requester_lng) : undefined;
      const rawPage = req.query.page ? parseInt(String(req.query.page), 10) : 1;
      const rawLimit = req.query.limit ? parseInt(String(req.query.limit), 10) : 20;
      const page = Number.isFinite(rawPage) && rawPage > 0 ? rawPage : 1;
      const limit = Number.isFinite(rawLimit) && rawLimit > 0 ? Math.min(rawLimit, 50) : 20;

      const results = await userService.searchProfiles({
        requesterId: req.user?.userId,
        query,
        category,
        skillId,
        h3Index,
        requesterLat: Number.isFinite(requesterLat) ? requesterLat : undefined,
        requesterLng: Number.isFinite(requesterLng) ? requesterLng : undefined,
        page,
        limit,
      });

      res.status(200).json(results);
    } catch (error) {
      next(error);
    }
  }

  public async deleteAccount(req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.userId;
      if (!userId) {
        throw new AppError({
          code: 'UNAUTHORIZED',
          message: 'Authenticated user ID is missing.',
          statusCode: 401,
        });
      }

      await userService.deleteUser(userId);
      res.status(200).json({
        success: true,
        message: 'User account and all personal records have been permanently purged (GDPR).',
      });
    } catch (error) {
      next(error);
    }
  }
}

export const userController = new UserController();
