import { Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { authService } from './auth.service.js';

const GoogleAuthSchema = z.object({
  id_token: z.string().min(1, 'Google ID token is required'),
  display_name: z.string().nullable().optional(),
  email: z.string().email().nullable().optional(),
  avatar_url: z.string().url().nullable().optional(),
});

export class AuthController {
  public async loginWithGoogle(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const validated = GoogleAuthSchema.parse(req.body);

      const result = await authService.authenticateGoogle({
        idToken: validated.id_token,
        displayNameOverride: validated.display_name ?? undefined,
        emailOverride: validated.email ?? undefined,
        avatarUrlOverride: validated.avatar_url ?? undefined,
      });

      res.status(200).json(result);
    } catch (error) {
      next(error);
    }
  }
}

export const authController = new AuthController();
