import { MatchFactorScore, MatchScoreResult, Post } from '../model/Models';
import { GeoUtil } from './GeoUtil';
import { TextUtil } from './TextUtil';
import { PhashUtil } from './PhashUtil';

const HOUR: number = 3600000;
const DAY: number = 86400000;
const WEIGHTS: number[] = [0.25, 0.25, 0.15, 0.25, 0.10];

export class MatchEngine {
  static readonly MAX_TIME_DIFF: number = 14 * DAY;
  static readonly MAX_DISTANCE: number = 3000;
  static readonly THRESHOLD: number = 0.60;

  static categoryCompatible(a: string, b: string): boolean {
    if (a === b) {
      return true;
    }
    return MatchEngine.categoryGroup(a) === MatchEngine.categoryGroup(b);
  }

  static categoryGroup(category: string): string {
    if (category === '证件' || category === '钥匙' || category === '雨伞' || category === '水杯') {
      return '随身物品';
    }
    if (category === '数码' || category === '教材') {
      return '学习数码';
    }
    if (category === '衣物') {
      return '衣物';
    }
    return '其他';
  }

  static timeScore(a: Post, b: Post): number {
    const diff: number = Math.abs(a.eventTime - b.eventTime);
    return Math.exp(-diff / (72 * HOUR));
  }

  static locationScore(a: Post, b: Post): number {
    const distance: number = GeoUtil.haversine(a.latitude, a.longitude, b.latitude, b.longitude);
    return Math.exp(-distance / 500);
  }

  static categoryScore(a: Post, b: Post): number {
    if (a.category === b.category) {
      return 1;
    }
    if (MatchEngine.categoryGroup(a.category) === MatchEngine.categoryGroup(b.category)) {
      return 0.6;
    }
    return 0;
  }

  static canBeCandidate(a: Post, b: Post): boolean {
    if (a.type === b.type) {
      return false;
    }
    if (Math.abs(a.eventTime - b.eventTime) > MatchEngine.MAX_TIME_DIFF) {
      return false;
    }
    const distance: number = GeoUtil.haversine(a.latitude, a.longitude, b.latitude, b.longitude);
    if (distance > MatchEngine.MAX_DISTANCE) {
      return false;
    }
    return MatchEngine.categoryCompatible(a.category, b.category);
  }

  static score(a: Post, b: Post, corpus: string[]): MatchScoreResult {
    const textScore: number = TextUtil.similarity(a.description, b.description, corpus);
    const imageScore: number = PhashUtil.similarity(a.phash, b.phash);
    const factors: MatchFactorScore[] = [
      { key: 'time', label: '时间邻近', score: MatchEngine.timeScore(a, b), weight: WEIGHTS[0], used: true },
      { key: 'location', label: '地点距离', score: MatchEngine.locationScore(a, b), weight: WEIGHTS[1], used: true },
      { key: 'category', label: '品类一致', score: MatchEngine.categoryScore(a, b), weight: WEIGHTS[2], used: true },
      { key: 'text', label: '描述相似', score: textScore, weight: WEIGHTS[3], used: true },
      { key: 'image', label: '图片相似', score: imageScore >= 0 ? imageScore : 0, weight: WEIGHTS[4], used: imageScore >= 0 }
    ];
    let total: number = 0;
    let usedWeight: number = 0;
    factors.forEach((factor: MatchFactorScore) => {
      if (factor.used) {
        total += factor.score * factor.weight;
        usedWeight += factor.weight;
      }
    });
    if (usedWeight > 0) {
      total = total / usedWeight;
    }
    return { total: total, factors: factors };
  }

  static parseFactors(json: string): MatchFactorScore[] {
    try {
      const parsed: MatchFactorScore[] = JSON.parse(json) as MatchFactorScore[];
      return parsed;
    } catch (e) {
      return [];
    }
  }
}
