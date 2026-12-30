export class DateUtil {
  static format(ms: number): string {
    if (!ms) {
      return '—';
    }
    const d: Date = new Date(ms);
    const y: number = d.getFullYear();
    const m: number = d.getMonth() + 1;
    const day: number = d.getDate();
    const h: number = d.getHours();
    const min: number = d.getMinutes();
    return `${y}-${DateUtil.pad(m)}-${DateUtil.pad(day)} ${DateUtil.pad(h)}:${DateUtil.pad(min)}`;
  }

  static formatShort(ms: number): string {
    if (!ms) {
      return '—';
    }
    const d: Date = new Date(ms);
    return `${d.getMonth() + 1}月${d.getDate()}日 ${DateUtil.pad(d.getHours())}:${DateUtil.pad(d.getMinutes())}`;
  }

  static nowInput(): string {
    return DateUtil.format(Date.now());
  }

  static parseInput(text: string): number {
    const t: string = text.trim().replace(/-/g, '/');
    const value: number = new Date(t).getTime();
    return isNaN(value) ? 0 : value;
  }

  static pad(n: number): string {
    return n < 10 ? '0' + n.toString() : n.toString();
  }
}
