import { util } from '@kit.ArkTS';

export class IdUtil {
  static uuid(): string {
    try {
      return util.generateRandomUUID(true);
    } catch (e) {
      return `id-${Date.now()}-${Math.floor(Math.random() * 1000000)}`;
    }
  }

  static pickupCode(): string {
    return Math.floor(1000 + Math.random() * 9000).toString();
  }
}
