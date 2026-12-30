import { relationalStore } from '@kit.ArkData';
import { Post, PostFilter, PostStatus, PostType } from '../model/Models';
import { DatabaseHelper } from './DatabaseHelper';

export interface PostRepository {
  list(filter: PostFilter): Promise<Post[]>;
  getById(id: string): Promise<Post | null>;
  insert(post: Post): Promise<void>;
  updateStatus(id: string, status: string): Promise<void>;
  listByUser(userId: string): Promise<Post[]>;
  count(): Promise<number>;
}

export class LocalPostRepository implements PostRepository {
  async list(filter: PostFilter): Promise<Post[]> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    let sql: string = 'SELECT * FROM post WHERE 1 = 1';
    const args: relationalStore.ValueType[] = [];
    if (filter.type && filter.type !== 'ALL') {
      sql += ' AND type = ?';
      args.push(filter.type);
    }
    if (filter.category && filter.category !== '全部') {
      sql += ' AND category = ?';
      args.push(filter.category);
    }
    if (filter.status) {
      sql += ' AND status = ?';
      args.push(filter.status);
    }
    if (filter.userId) {
      sql += ' AND user_id = ?';
      args.push(filter.userId);
    }
    if (filter.keyword && filter.keyword.trim().length > 0) {
      sql += ' AND (title LIKE ? OR description LIKE ? OR location_name LIKE ?)';
      const keyword: string = `%${filter.keyword.trim()}%`;
      args.push(keyword);
      args.push(keyword);
      args.push(keyword);
    }
    sql += ' ORDER BY created_at DESC';
    const result: relationalStore.ResultSet = await store.querySql(sql, args);
    const posts: Post[] = [];
    while (result.goToNextRow()) {
      posts.push(LocalPostRepository.mapPost(result));
    }
    result.close();
    return posts;
  }

  async getById(id: string): Promise<Post | null> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql('SELECT * FROM post WHERE id = ?', [id]);
    let post: Post | null = null;
    if (result.goToFirstRow()) {
      post = LocalPostRepository.mapPost(result);
    }
    result.close();
    return post;
  }

  async insert(post: Post): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    await store.insert('post', DatabaseHelper.postBucket(post));
  }

  async updateStatus(id: string, status: string): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const predicates: relationalStore.RdbPredicates = new relationalStore.RdbPredicates('post');
    predicates.equalTo('id', id);
    await store.update({
      'status': status,
      'updated_at': Date.now()
    }, predicates);
  }

  async listByUser(userId: string): Promise<Post[]> {
    return this.list({ userId: userId });
  }

  async count(): Promise<number> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql('SELECT COUNT(*) AS c FROM post');
    let count: number = 0;
    if (result.goToFirstRow()) {
      count = result.getLong(result.getColumnIndex('c'));
    }
    result.close();
    return count;
  }

  static getStringOrEmpty(result: relationalStore.ResultSet, column: string): string {
    const index: number = result.getColumnIndex(column);
    return result.isColumnNull(index) ? '' : result.getString(index);
  }

  static mapPost(result: relationalStore.ResultSet): Post {
    return {
      id: result.getString(result.getColumnIndex('id')),
      userId: result.getString(result.getColumnIndex('user_id')),
      type: result.getString(result.getColumnIndex('type')) as PostType,
      title: result.getString(result.getColumnIndex('title')),
      description: result.getString(result.getColumnIndex('description')),
      category: result.getString(result.getColumnIndex('category')),
      eventTime: result.getLong(result.getColumnIndex('event_time')),
      locationName: result.getString(result.getColumnIndex('location_name')),
      latitude: result.getDouble(result.getColumnIndex('latitude')),
      longitude: result.getDouble(result.getColumnIndex('longitude')),
      imagePath: LocalPostRepository.getStringOrEmpty(result, 'image_path'),
      phash: LocalPostRepository.getStringOrEmpty(result, 'phash'),
      status: result.getString(result.getColumnIndex('status')) as PostStatus,
      createdAt: result.getLong(result.getColumnIndex('created_at')),
      updatedAt: result.getLong(result.getColumnIndex('updated_at'))
    };
  }
}

export const postRepo: PostRepository = new LocalPostRepository();
