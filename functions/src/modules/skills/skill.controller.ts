import { Request, Response, NextFunction } from 'express';
import { skillService } from './skill.service.js';

export class SkillController {
  public async listSkills(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const category = req.query.category ? String(req.query.category).trim() : undefined;
      const query = req.query.query ? String(req.query.query).trim() : undefined;

      const skills = await skillService.listSkills({ category, query });
      res.status(200).json({ data: skills });
    } catch (error) {
      next(error);
    }
  }
}

export const skillController = new SkillController();
