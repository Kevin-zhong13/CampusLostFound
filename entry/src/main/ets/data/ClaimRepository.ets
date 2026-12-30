import { relationalStore } from '@kit.ArkData';
import { ClaimRecord } from '../model/Models';
import { DatabaseHelper } from './DatabaseHelper';

export interface ClaimRepository {
  insert(claim: ClaimRecord): Promise<void>;
  getByMatchId(matchId: string): Promise<ClaimRecord | null>;
  getById(id: string): Promise<ClaimRecord | null>;
  updateFlags(claim: ClaimRecord): Promise<void>;
  setPickupCode(id: string, code: string): Promise<void>;
  close(id: string, reason: string): Promise<void>;
}

export class LocalClaimRepository implements ClaimRepository {
  async insert(claim: ClaimRecord): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    await store.insert('claim', {
      'id': claim.id,
      'match_id': claim.matchId,
      'initiator_id': claim.initiatorId,
      'lost_confirmed': claim.lostConfirmed,
      'found_confirmed': claim.foundConfirmed,
      'pickup_code': claim.pickupCode,
      'close_reason': claim.closeReason,
      'created_at': claim.createdAt,
      'updated_at': claim.updatedAt
    });
  }

  async getByMatchId(matchId: string): Promise<ClaimRecord | null> {
    return this.queryOne('SELECT * FROM claim WHERE match_id = ?', [matchId]);
  }

  async getById(id: string): Promise<ClaimRecord | null> {
    return this.queryOne('SELECT * FROM claim WHERE id = ?', [id]);
  }

  async queryOne(sql: string, args: relationalStore.ValueType[]): Promise<ClaimRecord | null> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    const result: relationalStore.ResultSet = await store.querySql(sql, args);
    let claim: ClaimRecord | null = null;
    if (result.goToFirstRow()) {
      claim = LocalClaimRepository.mapClaim(result);
    }
    result.close();
    return claim;
  }

  async updateFlags(claim: ClaimRecord): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    await store.executeSql(
      'UPDATE claim SET lost_confirmed = ?, found_confirmed = ?, updated_at = ? WHERE id = ?',
      [claim.lostConfirmed, claim.foundConfirmed, Date.now(), claim.id]
    );
  }

  async setPickupCode(id: string, code: string): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    await store.executeSql(
      'UPDATE claim SET pickup_code = ?, updated_at = ? WHERE id = ?',
      [code, Date.now(), id]
    );
  }

  async close(id: string, reason: string): Promise<void> {
    const store: relationalStore.RdbStore = DatabaseHelper.getStore();
    await store.executeSql(
      'UPDATE claim SET close_reason = ?, updated_at = ? WHERE id = ?',
      [reason, Date.now(), id]
    );
  }

  static mapClaim(result: relationalStore.ResultSet): ClaimRecord {
    const pickupIndex: number = result.getColumnIndex('pickup_code');
    const reasonIndex: number = result.getColumnIndex('close_reason');
    return {
      id: result.getString(result.getColumnIndex('id')),
      matchId: result.getString(result.getColumnIndex('match_id')),
      initiatorId: result.getString(result.getColumnIndex('initiator_id')),
      lostConfirmed: result.getLong(result.getColumnIndex('lost_confirmed')),
      foundConfirmed: result.getLong(result.getColumnIndex('found_confirmed')),
      pickupCode: result.isColumnNull(pickupIndex) ? '' : result.getString(pickupIndex),
      closeReason: result.isColumnNull(reasonIndex) ? '' : result.getString(reasonIndex),
      createdAt: result.getLong(result.getColumnIndex('created_at')),
      updatedAt: result.getLong(result.getColumnIndex('updated_at'))
    };
  }
}

export const claimRepo: ClaimRepository = new LocalClaimRepository();
