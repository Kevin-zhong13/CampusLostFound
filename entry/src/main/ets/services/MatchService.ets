import { ClaimRecord, ClaimView, MatchRecord, MatchStatus, NotificationRecord, Post, PostStatus } from '../model/Models';
import { postRepo } from '../data/PostRepository';
import { matchRepo } from '../data/MatchRepository';
import { claimRepo } from '../data/ClaimRepository';
import { notificationRepo } from '../data/NotificationRepository';
import { MatchEngine } from '../match/MatchEngine';
import { ClaimEvent, ClaimStateMachine } from '../claim/ClaimStateMachine';
import { IdUtil } from '../utils/IdUtil';
import { AppState } from './AppState';

export class MatchService {
  static async ensureMatches(postId: string): Promise<MatchRecord[]> {
    const existing: MatchRecord[] = await matchRepo.listForPost(postId);
    if (existing.length > 0) {
      return existing;
    }
    return MatchService.generateForPost(postId);
  }

  static async generateForPost(postId: string): Promise<MatchRecord[]> {
    const current: Post | null = await postRepo.getById(postId);
    if (current === null) {
      return [];
    }
    if (current.status !== PostStatus.PENDING_MATCH) {
      return matchRepo.listForPost(postId);
    }
    const opposite: string = current.type === 'LOST' ? 'FOUND' : 'LOST';
    const candidates: Post[] = await postRepo.list({
      type: opposite,
      status: PostStatus.PENDING_MATCH
    });
    const valid: Post[] = [];
    candidates.forEach((candidate: Post) => {
      if (candidate.id !== current.id && MatchEngine.canBeCandidate(current, candidate)) {
        valid.push(candidate);
      }
    });
    const corpus: string[] = [current.description];
    valid.forEach((candidate: Post) => {
      corpus.push(candidate.description);
    });
    const existingMatches: MatchRecord[] = await matchRepo.listForPost(postId);
    const existingPairs: string[] = [];
    existingMatches.forEach((item: MatchRecord) => {
      existingPairs.push(`${item.lostPostId}|${item.foundPostId}`);
    });
    const matchedPostIds: string[] = [];
    for (const candidate of valid) {
      const result = MatchEngine.score(current, candidate, corpus);
      if (result.total < MatchEngine.THRESHOLD) {
        continue;
      }
      const lostId: string = current.type === 'LOST' ? current.id : candidate.id;
      const foundId: string = current.type === 'FOUND' ? current.id : candidate.id;
      const lostPost: Post = current.type === 'LOST' ? current : candidate;
      const foundPost: Post = current.type === 'FOUND' ? current : candidate;
      if (matchedPostIds.indexOf(lostId) < 0) {
        matchedPostIds.push(lostId);
      }
      if (matchedPostIds.indexOf(foundId) < 0) {
        matchedPostIds.push(foundId);
      }
      // BUG-001 修复：该组合已有匹配记录时不再重复插入、不再重复发“发现潜在匹配”通知
      const pairKey: string = `${lostId}|${foundId}`;
      if (existingPairs.indexOf(pairKey) >= 0) {
        continue;
      }
      const match: MatchRecord = {
        id: IdUtil.uuid(),
        lostPostId: lostId,
        foundPostId: foundId,
        totalScore: result.total,
        factorJson: JSON.stringify(result.factors),
        status: MatchStatus.SUGGESTED,
        createdAt: Date.now()
      };
      await matchRepo.insertIfAbsent(match);
      existingPairs.push(pairKey);
      await MatchService.notify(lostPost.userId, 'MATCH', '发现潜在匹配',
        `你的失物「${lostPost.title}」与一条招领信息匹配，匹配度 ${Math.round(result.total * 100)}%。`, match.id);
      await MatchService.notify(foundPost.userId, 'MATCH', '发现潜在匹配',
        `你发布的招领「${foundPost.title}」与一条失物信息匹配，匹配度 ${Math.round(result.total * 100)}%。`, match.id);
    }
    // BUG-003 修复：生成匹配后，匹配两端的帖子都置为 MATCHED
    for (const matchedId of matchedPostIds) {
      await postRepo.updateStatus(matchedId, PostStatus.MATCHED);
    }
    return matchRepo.listForPost(postId);
  }

  static async startClaim(matchId: string, userId: string): Promise<ClaimRecord | null> {
    const existing: ClaimRecord | null = await claimRepo.getByMatchId(matchId);
    if (existing !== null) {
      return existing;
    }
    const match: MatchRecord | null = await matchRepo.getById(matchId);
    if (match === null) {
      return null;
    }
    const lostPost: Post | null = await postRepo.getById(match.lostPostId);
    const foundPost: Post | null = await postRepo.getById(match.foundPostId);
    if (lostPost === null || foundPost === null) {
      return null;
    }
    const isLost: boolean = lostPost.userId === userId;
    const claim: ClaimRecord = {
      id: IdUtil.uuid(),
      matchId: matchId,
      initiatorId: userId,
      lostConfirmed: isLost ? 1 : 0,
      foundConfirmed: isLost ? 0 : 1,
      pickupCode: '',
      closeReason: '',
      createdAt: Date.now(),
      updatedAt: Date.now()
    };
    await claimRepo.insert(claim);
    await matchRepo.updateStatus(matchId, MatchStatus.ACTIVE);
    await postRepo.updateStatus(lostPost.id, PostStatus.MATCHED);
    await postRepo.updateStatus(foundPost.id, PostStatus.MATCHED);
    await MatchService.notify(isLost ? foundPost.userId : lostPost.userId, 'CONFIRM',
      '对方已发起认领', '请进入“我的匹配”查看并确认。', matchId);
    return claim;
  }

  static async confirmClaim(claimId: string, userId: string): Promise<ClaimView | null> {
    const claim: ClaimRecord | null = await claimRepo.getById(claimId);
    if (claim === null) {
      return null;
    }
    const match: MatchRecord | null = await matchRepo.getById(claim.matchId);
    if (match === null) {
      return null;
    }
    const lostPost: Post | null = await postRepo.getById(match.lostPostId);
    const foundPost: Post | null = await postRepo.getById(match.foundPostId);
    if (lostPost === null || foundPost === null) {
      return null;
    }
    const isLost: boolean = lostPost.userId === userId;
    if (isLost) {
      claim.lostConfirmed = 1;
    } else {
      claim.foundConfirmed = 1;
    }
    const both: boolean = claim.lostConfirmed === 1 && claim.foundConfirmed === 1;
    await claimRepo.updateFlags(claim);
    if (both) {
      const nextStatus: string = ClaimStateMachine.transition(PostStatus.MATCHED, ClaimEvent.BOTH_CONFIRMED);
      await postRepo.updateStatus(lostPost.id, nextStatus);
      await postRepo.updateStatus(foundPost.id, nextStatus);
      const code: string = IdUtil.pickupCode();
      await claimRepo.setPickupCode(claim.id, code);
      await matchRepo.updateStatus(claim.matchId, MatchStatus.ACTIVE);
      await MatchService.notify(lostPost.userId, 'CONFIRM', '双方已确认',
        `认领已进入认领中，取件码 ${code}。`, claim.matchId);
      await MatchService.notify(foundPost.userId, 'CONFIRM', '双方已确认',
        `认领已进入认领中，取件码 ${code}。`, claim.matchId);
    } else {
      await MatchService.notify(isLost ? foundPost.userId : lostPost.userId, 'CONFIRM',
        '对方已确认', '请进入“我的匹配”完成确认。', claim.matchId);
    }
    return MatchService.getClaimView(claim.matchId, userId);
  }

  static async markReturned(claimId: string, userId: string): Promise<ClaimView | null> {
    const claim: ClaimRecord | null = await claimRepo.getById(claimId);
    if (claim === null) {
      return null;
    }
    const match: MatchRecord | null = await matchRepo.getById(claim.matchId);
    if (match === null) {
      return null;
    }
    const lostPost: Post | null = await postRepo.getById(match.lostPostId);
    const foundPost: Post | null = await postRepo.getById(match.foundPostId);
    if (lostPost === null || foundPost === null) {
      return null;
    }
    const nextStatus: string = ClaimStateMachine.transition(PostStatus.CLAIMING, ClaimEvent.RETURNED);
    await postRepo.updateStatus(lostPost.id, nextStatus);
    await postRepo.updateStatus(foundPost.id, nextStatus);
    await MatchService.notify(lostPost.userId, 'RETURNED', '物品已归还',
      `「${lostPost.title}」已完成归还，请确认后关闭。`, claim.matchId);
    await MatchService.notify(foundPost.userId, 'RETURNED', '物品已归还',
      `「${foundPost.title}」已完成归还，请确认后关闭。`, claim.matchId);
    return MatchService.getClaimView(claim.matchId, userId);
  }

  static async closeClaim(claimId: string, reason: string): Promise<void> {
    const claim: ClaimRecord | null = await claimRepo.getById(claimId);
    if (claim === null) {
      return;
    }
    const match: MatchRecord | null = await matchRepo.getById(claim.matchId);
    if (match === null) {
      return;
    }
    const lostPost: Post | null = await postRepo.getById(match.lostPostId);
    const foundPost: Post | null = await postRepo.getById(match.foundPostId);
    if (lostPost !== null) {
      await postRepo.updateStatus(lostPost.id, PostStatus.CLOSED);
    }
    if (foundPost !== null) {
      await postRepo.updateStatus(foundPost.id, PostStatus.CLOSED);
    }
    await claimRepo.close(claim.id, reason);
    await matchRepo.updateStatus(claim.matchId, MatchStatus.CLOSED);
  }

  static async getClaimView(matchId: string, userId: string): Promise<ClaimView | null> {
    const claim: ClaimRecord | null = await claimRepo.getByMatchId(matchId);
    if (claim === null) {
      return null;
    }
    const match: MatchRecord | null = await matchRepo.getById(matchId);
    if (match === null) {
      return null;
    }
    const lostPost: Post | null = await postRepo.getById(match.lostPostId);
    const foundPost: Post | null = await postRepo.getById(match.foundPostId);
    if (lostPost === null || foundPost === null) {
      return null;
    }
    const status: string = lostPost.status;
    const isLostOwner: boolean = lostPost.userId === userId;
    const myConfirmed: boolean = isLostOwner ? claim.lostConfirmed === 1 : claim.foundConfirmed === 1;
    return {
      claim: claim,
      match: match,
      lostPost: lostPost,
      foundPost: foundPost,
      status: status,
      isLostOwner: isLostOwner,
      canConfirm: status === PostStatus.MATCHED && !myConfirmed,
      canReturn: status === PostStatus.CLAIMING,
      canClose: status === PostStatus.RETURNED || status === PostStatus.MATCHED || status === PostStatus.CLAIMING
    };
  }

  static async notify(userId: string, type: string, title: string, body: string, relatedId: string): Promise<void> {
    const notification: NotificationRecord = {
      id: IdUtil.uuid(),
      userId: userId,
      type: type,
      title: title,
      body: body,
      relatedId: relatedId,
      isRead: 0,
      createdAt: Date.now()
    };
    await notificationRepo.add(notification);
  }

  static async refreshStatusText(postId: string): Promise<string> {
    const post: Post | null = await postRepo.getById(postId);
    return post === null ? 'PENDING_MATCH' : post.status;
  }

  static currentUser(): string {
    return AppState.currentUserId;
  }
}
