import { UserRole } from '../model/Models';

export class AppState {
  static readonly LOST_USER_ID: string = 'u-lost';
  static readonly FOUND_USER_ID: string = 'u-found';
  static readonly ADMIN_USER_ID: string = 'u-admin';

  static currentUserId: string = AppState.LOST_USER_ID;
  static currentUserName: string = '林同学';
  static currentUserRole: UserRole = UserRole.STUDENT;

  static switchToLost(): void {
    AppState.currentUserId = AppState.LOST_USER_ID;
    AppState.currentUserName = '林同学';
    AppState.currentUserRole = UserRole.STUDENT;
    AppStorage.setOrCreate<string>('currentUserId', AppState.currentUserId);
    AppStorage.setOrCreate<string>('currentUserName', AppState.currentUserName);
    AppState.refresh();
  }

  static switchToFound(): void {
    AppState.currentUserId = AppState.FOUND_USER_ID;
    AppState.currentUserName = '周同学';
    AppState.currentUserRole = UserRole.STUDENT;
    AppStorage.setOrCreate<string>('currentUserId', AppState.currentUserId);
    AppStorage.setOrCreate<string>('currentUserName', AppState.currentUserName);
    AppState.refresh();
  }

  static isLostUser(): boolean {
    return AppState.currentUserId === AppState.LOST_USER_ID;
  }

  static refresh(): void {
    AppStorage.setOrCreate<number>('refreshTick', Date.now());
  }
}
