import { relationalStore } from '@kit.ArkData';
import { MatchRecord, MatchStatus } from '../model/Models';
import { DatabaseHelper } from './DatabaseHelper';

export interface MatchRepository {
  insertIfAbsent(match: MatchRecord): Promise<void>;
  listForPost(postId: string): Promise<MatchRecord[]>;
  listForUser(userId: string): Promise<MatchRecord[]>;
  getById(id: string): Promise<MatchRecord | null>;
  updateStatus(id: string, status: string): Promise<void>;
}

export class LocalMatchRepository implements MatchRepository {
  async insertIfAbsent(match: MatchRecord): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    await store.executeSql(
      `INSERT OR IGNORE INTO match_record
       (id, lost_post_id, found_post_id, total_score, factor_json, status, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [match.id, match.lostPostId, match.foundPostId, match.totalScore,
        match.factorJson, match.status, match.createdAt]
    );
  }

  async listForPost(postId: string): Promise<MatchRecord[]> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql(
      'SELECT * FROM match_record WHERE lost_post_id = ? OR found_post_id = ? ORDER BY total_score DESC',
      [postId, postId]
    );
    const matches: MatchRecord[] = [];
    while (result.goToNextRow()) {
      matches.push(LocalMatchRepository.mapMatch(result));
    }
    result.close();
    return matches;
  }

  async listForUser(userId: string): Promise<MatchRecord[]> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql(
      `SELECT m.* FROM match_record m
       JOIN post lp ON lp.id = m.lost_post_id
       JOIN post fp ON fp.id = m.found_post_id
       WHERE lp.user_id = ? OR fp.user_id = ?
       ORDER BY m.created_at DESC`,
      [userId, userId]
    );
    const matches: MatchRecord[] = [];
    while (result.goToNextRow()) {
      matches.push(LocalMatchRepository.mapMatch(result));
    }
    result.close();
    return matches;
  }

  async getById(id: string): Promise<MatchRecord | null> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql(
      'SELECT * FROM match_record WHERE id = ?', [id]
    );
    let match: MatchRecord | null = null;
    if (result.goToFirstRow()) {
      match = LocalMatchRepository.mapMatch(result);
    }
    result.close();
    return match;
  }

  async updateStatus(id: string, status: string): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const predicates: relationalStore.RdbPredicates = new relationalStore.RdbPredicates('match_record');
    predicates.equalTo('id', id);
    await store.update({ 'status': status }, predicates);
  }

  static mapMatch(result: relationalStore.ResultSet): MatchRecord {
    return {
      id: result.getString(result.getColumnIndex('id')),
      lostPostId: result.getString(result.getColumnIndex('lost_post_id')),
      foundPostId: result.getString(result.getColumnIndex('found_post_id')),
      totalScore: result.getDouble(result.getColumnIndex('total_score')),
      factorJson: result.getString(result.getColumnIndex('factor_json')),
      status: result.getString(result.getColumnIndex('status')) as MatchStatus,
      createdAt: result.getLong(result.getColumnIndex('created_at'))
    };
  }
}

export const matchRepo: MatchRepository = new LocalMatchRepository();
