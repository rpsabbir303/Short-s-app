import { Types } from 'mongoose';
import { StatusCodes } from 'http-status-codes';
import AppError from '../../../errors/AppError';
import { Category } from '../category/category.model';
import { IMovie } from './movieManagement.interface';

const toObjectId = (value: unknown): Types.ObjectId => {
     if (value instanceof Types.ObjectId) {
          return value;
     }
     return new Types.ObjectId(String(value));
};

/** Parse categoryIds from JSON body or multipart form (string / array). */
export const parseCategoryIdsInput = (raw: unknown): Types.ObjectId[] => {
     if (raw == null || raw === '') {
          return [];
     }

     if (Array.isArray(raw)) {
          return raw.filter(Boolean).map((id) => toObjectId(id));
     }

     if (typeof raw === 'string') {
          const trimmed = raw.trim();
          if (!trimmed) {
               return [];
          }
          try {
               const parsed = JSON.parse(trimmed);
               if (Array.isArray(parsed)) {
                    return parsed.filter(Boolean).map((id) => toObjectId(id));
               }
          } catch {
               // single id string
          }
          return [toObjectId(trimmed)];
     }

     return [toObjectId(raw)];
};

/**
 * Resolves categoryIds, primary categoryId/category, and category name list.
 * Accepts categoryIds and/or legacy single categoryId.
 */
export const resolveMovieCategories = async (
     payload: Partial<IMovie> & { categoryIds?: unknown },
): Promise<{
     categoryIds: Types.ObjectId[];
     categories: string[];
     categoryId: Types.ObjectId;
     category: string;
}> => {
     let ids = parseCategoryIdsInput(payload.categoryIds);

     if (ids.length === 0 && payload.categoryId) {
          ids = [toObjectId(payload.categoryId)];
     }

     if (ids.length === 0) {
          throw new AppError(StatusCodes.BAD_REQUEST, 'At least one category is required');
     }

     const uniqueIds = [...new Map(ids.map((id) => [id.toString(), id])).values()];

     const foundCategories = await Category.find({ _id: { $in: uniqueIds } });
     if (foundCategories.length !== uniqueIds.length) {
          throw new AppError(StatusCodes.BAD_REQUEST, 'One or more categories not found');
     }

     const categoryById = new Map(foundCategories.map((c) => [c._id.toString(), c]));
     const orderedCategories = uniqueIds.map((id) => categoryById.get(id.toString())!);
     const primary = orderedCategories[0];

     return {
          categoryIds: uniqueIds,
          categories: orderedCategories.map((c) => c.name),
          categoryId: primary._id as Types.ObjectId,
          category: primary.name,
     };
};
