export enum PostType {
  LOST = 'LOST',
  FOUND = 'FOUND'
}

export enum PostStatus {
  PENDING_MATCH = 'PENDING_MATCH',
  MATCHED = 'MATCHED',
  CLAIMING = 'CLAIMING',
  RETURNED = 'RETURNED',
  CLOSED = 'CLOSED'
}

export enum MatchStatus {
  SUGGESTED = 'SUGGESTED',
  ACTIVE = 'ACTIVE',
  REJECTED = 'REJECTED',
  CLOSED = 'CLOSED'
}

export enum UserRole {
  STUDENT = 'STUDENT',
  ADMIN = 'ADMIN'
}

export interface AppUser {
  id: string;
  nickname: string;
  avatar: string;
  role: UserRole;
  passwordHash: string;
  createdAt: number;
}

export interface Post {
  id: string;
  userId: string;
  type: PostType;
  title: string;
  description: string;
  category: string;
  eventTime: number;
  locationName: string;
  latitude: number;
  longitude: number;
  imagePath: string;
  phash: string;
  status: PostStatus;
  createdAt: number;
  updatedAt: number;
}

export interface PostFilter {
  type?: string;
  keyword?: string;
  category?: string;
  status?: string;
  userId?: string;
}

export interface MatchRecord {
  id: string;
  lostPostId: string;
  foundPostId: string;
  totalScore: number;
  factorJson: string;
  status: MatchStatus;
  createdAt: number;
}

export interface ClaimRecord {
  id: string;
  matchId: string;
  initiatorId: string;
  lostConfirmed: number;
  foundConfirmed: number;
  pickupCode: string;
  closeReason: string;
  createdAt: number;
  updatedAt: number;
}

export interface NotificationRecord {
  id: string;
  userId: string;
  type: string;
  title: string;
  body: string;
  relatedId: string;
  isRead: number;
  createdAt: number;
}

export interface MatchFactorScore {
  key: string;
  label: string;
  score: number;
  weight: number;
  used: boolean;
}

export interface MatchScoreResult {
  total: number;
  factors: MatchFactorScore[];
}

export interface ClaimView {
  claim: ClaimRecord;
  match: MatchRecord;
  lostPost: Post;
  foundPost: Post;
  status: string;
  isLostOwner: boolean;
  canConfirm: boolean;
  canReturn: boolean;
  canClose: boolean;
}

export interface RouteParams {
  postId?: string;
  matchId?: string;
}
