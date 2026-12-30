export class ClaimEvent {
  static readonly MATCH_FOUND: string = 'MATCH_FOUND';
  static readonly BOTH_CONFIRMED: string = 'BOTH_CONFIRMED';
  static readonly RETURNED: string = 'RETURNED';
  static readonly CANCEL: string = 'CANCEL';
  static readonly TIMEOUT: string = 'TIMEOUT';
  static readonly DISPUTE: string = 'DISPUTE';
  static readonly ARCHIVE: string = 'ARCHIVE';
}

export class ClaimStateMachine {
  static transition(current: string, event: string): string {
    if (current === 'PENDING_MATCH' && event === ClaimEvent.MATCH_FOUND) {
      return 'MATCHED';
    }
    if (current === 'MATCHED' && event === ClaimEvent.BOTH_CONFIRMED) {
      return 'CLAIMING';
    }
    if (current === 'MATCHED' &&
      (event === ClaimEvent.CANCEL || event === ClaimEvent.TIMEOUT)) {
      return 'CLOSED';
    }
    if (current === 'CLAIMING' && event === ClaimEvent.RETURNED) {
      return 'RETURNED';
    }
    if (current === 'CLAIMING' &&
      (event === ClaimEvent.CANCEL || event === ClaimEvent.TIMEOUT || event === ClaimEvent.DISPUTE)) {
      return 'CLOSED';
    }
    if (current === 'RETURNED' && event === ClaimEvent.ARCHIVE) {
      return 'CLOSED';
    }
    return current;
  }

  static canTransition(current: string, event: string): boolean {
    return ClaimStateMachine.transition(current, event) !== current;
  }
}
