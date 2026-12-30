import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AppUser, Post } from '../model/Models';
import { SEED_POSTS, SEED_USERS } from './SeedData';

const DB_NAME: string = 'campus_lost_found.db';

const CREATE_USER: string = `CREATE TABLE IF NOT EXISTS user (
  id TEXT PRIMARY KEY,
  nickname TEXT NOT NULL,
  avatar TEXT,
  role TEXT NOT NULL,
  password_hash TEXT,
  created_at INTEGER NOT NULL
)`;

const CREATE_POST: string = `CREATE TABLE IF NOT EXISTS post (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  category TEXT NOT NULL,
  event_time INTEGER NOT NULL,
  location_name TEXT NOT NULL,
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  image_path TEXT,
  phash TEXT,
  status TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)`;

const CREATE_MATCH: string = `CREATE TABLE IF NOT EXISTS match_record (
  id TEXT PRIMARY KEY,
  lost_post_id TEXT NOT NULL,
  found_post_id TEXT NOT NULL,
  total_score REAL NOT NULL,
  factor_json TEXT NOT NULL,
  status TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  UNIQUE(lost_post_id, found_post_id)
)`;

const CREATE_CLAIM: string = `CREATE TABLE IF NOT EXISTS claim (
  id TEXT PRIMARY KEY,
  match_id TEXT NOT NULL UNIQUE,
  initiator_id TEXT NOT NULL,
  lost_confirmed INTEGER NOT NULL DEFAULT 0,
  found_confirmed INTEGER NOT NULL DEFAULT 0,
  pickup_code TEXT,
  close_reason TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)`;

const CREATE_NOTIFICATION: string = `CREATE TABLE IF NOT EXISTS notification (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  related_id TEXT,
  is_read INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
)`;

const CREATE_INDEXES: string[] = [
  'CREATE INDEX IF NOT EXISTS idx_post_type_status_time ON post(type, status, event_time)',
  'CREATE INDEX IF NOT EXISTS idx_post_category ON post(category)',
  'CREATE INDEX IF NOT EXISTS idx_notification_user_read ON notification(user_id, is_read)'
];

export class DatabaseHelper {
  private static store: relationalStore.RdbStore | null = null;

  static async init(context: common.UIAbilityContext): Promise<void> {
    if (DatabaseHelper.store !== null) {
      return;
    }
    const config: relationalStore.StoreConfig = {
      name: DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S1
    };
    const store: relationalStore.RdbStore = await relationalStore.getRdbStore(context, config);
    await store.executeSql(CREATE_USER);
    await store.executeSql(CREATE_POST);
    await store.executeSql(CREATE_MATCH);
    await store.executeSql(CREATE_CLAIM);
    await store.executeSql(CREATE_NOTIFICATION);
    for (const sql of CREATE_INDEXES) {
      await store.executeSql(sql);
    }
    DatabaseHelper.store = store;
    await DatabaseHelper.seedIfNeeded();
  }

  static getStore(): relationalStore.RdbStore {
    if (DatabaseHelper.store === null) {
      throw new Error('Database not initialized');
    }
    return DatabaseHelper.store;
  }

  static async seedIfNeeded(): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql('SELECT COUNT(*) AS c FROM post');
    let count: number = 0;
    if (result.goToFirstRow()) {
      count = result.getLong(result.getColumnIndex('c'));
    }
    result.close();
    if (count > 0) {
      return;
    }
    for (const user of SEED_USERS) {
      await store.insert('user', DatabaseHelper.userBucket(user));
    }
    for (const post of SEED_POSTS) {
      await store.insert('post', DatabaseHelper.postBucket(post));
    }
  }

  static userBucket(user: AppUser): relationalStore.ValuesBucket {
    return {
      'id': user.id,
      'nickname': user.nickname,
      'avatar': user.avatar,
      'role': user.role,
      'password_hash': user.passwordHash,
      'created_at': user.createdAt
    };
  }

  static postBucket(post: Post): relationalStore.ValuesBucket {
    return {
      'id': post.id,
      'user_id': post.userId,
      'type': post.type,
      'title': post.title,
      'description': post.description,
      'category': post.category,
      'event_time': post.eventTime,
      'location_name': post.locationName,
      'latitude': post.latitude,
      'longitude': post.longitude,
      'image_path': post.imagePath,
      'phash': post.phash,
      'status': post.status,
      'created_at': post.createdAt,
      'updated_at': post.updatedAt
    };
  }
}
