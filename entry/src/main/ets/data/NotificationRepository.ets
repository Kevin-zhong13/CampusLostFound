import { relationalStore } from '@kit.ArkData';
import { NotificationRecord } from '../model/Models';
import { DatabaseHelper } from './DatabaseHelper';

export interface NotificationRepository {
  add(item: NotificationRecord): Promise<void>;
  listForUser(userId: string): Promise<NotificationRecord[]>;
  markAllRead(userId: string): Promise<void>;
  unreadCount(userId: string): Promise<number>;
}

export class LocalNotificationRepository implements NotificationRepository {
  async add(item: NotificationRecord): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    await store.insert('notification', {
      'id': item.id,
      'user_id': item.userId,
      'type': item.type,
      'title': item.title,
      'body': item.body,
      'related_id': item.relatedId,
      'is_read': item.isRead,
      'created_at': item.createdAt
    });
  }

  async listForUser(userId: string): Promise<NotificationRecord[]> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql(
      'SELECT * FROM notification WHERE user_id = ? ORDER BY created_at DESC', [userId]
    );
    const list: NotificationRecord[] = [];
    while (result.goToNextRow()) {
      list.push({
        id: result.getString(result.getColumnIndex('id')),
        userId: result.getString(result.getColumnIndex('user_id')),
        type: result.getString(result.getColumnIndex('type')),
        title: result.getString(result.getColumnIndex('title')),
        body: result.getString(result.getColumnIndex('body')),
        relatedId: result.getString(result.getColumnIndex('related_id')),
        isRead: result.getLong(result.getColumnIndex('is_read')),
        createdAt: result.getLong(result.getColumnIndex('created_at'))
      });
    }
    result.close();
    return list;
  }

  async markAllRead(userId: string): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    await store.executeSql('UPDATE notification SET is_read = 1 WHERE user_id = ?', [userId]);
  }

  async unreadCount(userId: string): Promise<number> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql(
      'SELECT COUNT(*) AS c FROM notification WHERE user_id = ? AND is_read = 0', [userId]
    );
    let count: number = 0;
    if (result.goToFirstRow()) {
      count = result.getLong(result.getColumnIndex('c'));
    }
    result.close();
    return count;
  }
}

export const notificationRepo: NotificationRepository = new LocalNotificationRepository();
