import { Post, PostStatus, PostType } from '../model/Models';
import { Theme } from '../common/Theme';

export class FormatUtil {
  static typeText(type: string): string {
    return type === PostType.LOST ? '失物' : '招领';
  }

  static statusText(status: string): string {
    if (status === PostStatus.PENDING_MATCH) {
      return '待匹配';
    }
    if (status === PostStatus.MATCHED) {
      return '已匹配';
    }
    if (status === PostStatus.CLAIMING) {
      return '认领中';
    }
    if (status === PostStatus.RETURNED) {
      return '已归还';
    }
    return '已关闭';
  }

  static statusColor(status: string): string {
    if (status === PostStatus.MATCHED) {
      return Theme.blue;
    }
    if (status === PostStatus.CLAIMING) {
      return Theme.orange;
    }
    if (status === PostStatus.RETURNED) {
      return Theme.green;
    }
    if (status === PostStatus.CLOSED) {
      return Theme.gray;
    }
    return Theme.purple;
  }

  static categoryColor(category: string): string {
    if (category === '证件') {
      return '#DEEBF7';
    }
    if (category === '钥匙') {
      return '#FFF2CC';
    }
    if (category === '雨伞') {
      return '#E2F0D9';
    }
    if (category === '水杯') {
      return '#FCE4D6';
    }
    if (category === '数码') {
      return '#E9DFF3';
    }
    if (category === '教材') {
      return '#DDEBF7';
    }
    if (category === '衣物') {
      return '#FBE2D5';
    }
    return '#EDEDED';
  }

  static categoryLetter(category: string): string {
    return category.length > 0 ? category.substring(0, 1) : '物';
  }

  static scorePercent(score: number): string {
    return Math.round(score * 100).toString() + '%';
  }

  static shortId(id: string): string {
    return id.length > 8 ? id.substring(0, 8) : id;
  }

  static postSummary(post: Post): string {
    return `${FormatUtil.typeText(post.type)} · ${post.category} · ${post.locationName}`;
  }
}
