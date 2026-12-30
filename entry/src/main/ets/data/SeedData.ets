import { AppUser, Post, PostStatus, PostType, UserRole } from '../model/Models';

class CampusLocation {
  name: string;
  lat: number;
  lng: number;

  constructor(name: string, lat: number, lng: number) {
    this.name = name;
    this.lat = lat;
    this.lng = lng;
  }
}

const MINUTE: number = 60000;
const HOUR: number = 3600000;
const DAY: number = 86400000;
const NOW: number = Date.now();

const LIBRARY: CampusLocation = new CampusLocation('图书馆', 32.0362, 118.7948);
const CANTEEN_1: CampusLocation = new CampusLocation('一食堂', 32.0390, 118.7980);
const CANTEEN_2: CampusLocation = new CampusLocation('二食堂', 32.0345, 118.7975);
const GYM: CampusLocation = new CampusLocation('体育馆', 32.0330, 118.7910);
const TEACHING_A: CampusLocation = new CampusLocation('教学楼A', 32.0375, 118.7960);
const DORM: CampusLocation = new CampusLocation('宿舍区', 32.0310, 118.8000);
const LAB: CampusLocation = new CampusLocation('实验楼', 32.0348, 118.7938);
const PARCEL: CampusLocation = new CampusLocation('快递站', 32.0315, 118.8005);
const SECURITY: CampusLocation = new CampusLocation('保卫处', 32.0405, 118.7870);

function makePost(id: string, userId: string, type: PostType, title: string, description: string,
  category: string, eventTime: number, location: CampusLocation, createdOffset: number,
  imagePath: string, phash: string): Post {
  return {
    id: id,
    userId: userId,
    type: type,
    title: title,
    description: description,
    category: category,
    eventTime: eventTime,
    locationName: location.name,
    latitude: location.lat,
    longitude: location.lng,
    imagePath: imagePath,
    phash: phash,
    status: PostStatus.PENDING_MATCH,
    createdAt: NOW - createdOffset,
    updatedAt: NOW - createdOffset
  };
}

export const SEED_USERS: AppUser[] = [
  { id: 'u-lost', nickname: '林同学', avatar: '', role: UserRole.STUDENT, passwordHash: '', createdAt: NOW - 30 * DAY },
  { id: 'u-found', nickname: '周同学', avatar: '', role: UserRole.STUDENT, passwordHash: '', createdAt: NOW - 30 * DAY },
  { id: 'u-admin', nickname: '管理员', avatar: '', role: UserRole.ADMIN, passwordHash: '', createdAt: NOW - 30 * DAY }
];

export const SEED_POSTS: Post[] = [
  makePost('seed-lost-01', 'u-lost', PostType.LOST, '丢了一个白色充电器',
    '白色充电头加一根黑色数据线，在图书馆一楼大厅充电时忘在插座上。',
    '数码', NOW - (1 * DAY + 2 * HOUR), LIBRARY, 1 * DAY + 2 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-lost-01.jpg', '0a6d85603d187f97'),
  makePost('seed-lost-02', 'u-lost', PostType.LOST, '丢了黑色皮带手表',
    '黑色皮质表带，银色表壳黑色表盘，在二食堂二楼吃饭时摘下来忘记拿。',
    '其他', NOW - (2 * DAY + 3 * HOUR), CANTEEN_2, 2 * DAY + 3 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-lost-02.jpg', '239c093c1ac5d67d'),
  makePost('seed-lost-03', 'u-lost', PostType.LOST, '丢了米白色保温杯',
    '米白色保温杯，杯身有 ASD 印字，在体育馆看台看比赛时落在座位下。',
    '水杯', NOW - (3 * DAY), GYM, 3 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-lost-03.jpg', '1cf3433cd10ed169'),
  makePost('seed-lost-04', 'u-lost', PostType.LOST, '丢了一个银色耳机盒',
    '银色华为耳机充电盒，盒盖有一道小划痕，在图书馆三楼窗口自习时落在桌上。',
    '数码', NOW - (4 * DAY), LIBRARY, 4 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-lost-04.jpg', '33c31c33619ee199'),
  makePost('seed-lost-05', 'u-lost', PostType.LOST, '丢了一支青色签字笔',
    '青色按动签字笔，笔夹是银色，在实验楼二楼教室听完课忘了拿。',
    '其他', NOW - (5 * DAY), LAB, 5 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-lost-05.jpg', '0feb0a4b6f41d231'),
  makePost('seed-lost-06', 'u-lost', PostType.LOST, '丢了一把黑色雨伞',
    '黑色三折伞，直柄，伞面有白色小标志，在教学楼A一楼大厅门边落下。',
    '雨伞', NOW - (6 * DAY), TEACHING_A, 6 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-lost-06.jpg', '3f37949f69400a65'),
  makePost('seed-lost-07', 'u-lost', PostType.LOST, '丢了一个黑色小铁盒',
    '黑色方形小铁盒，盒盖印着白色英文字母，在宿舍区楼下花坛边丢失。',
    '其他', NOW - (7 * DAY), DORM, 7 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-lost-07.jpg', '505ac2b2f0dcce66'),
  makePost('seed-lost-08', 'u-lost', PostType.LOST, '丢了一个狼人小玩偶',
    '黑色狼人造型的小玩偶，站在宿舍区书桌上当摆件，不知道被谁拿走了。',
    '其他', NOW - (10 * DAY), DORM, 10 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-lost-08.jpg', '73c4888ed9516735'),
  makePost('seed-lost-09', 'u-lost', PostType.LOST, '丢了黑色头戴式耳机',
    '黑色头戴式大耳机，耳罩是软垫，在实验楼机房上机时放在机箱旁。',
    '数码', NOW - (13 * DAY), LAB, 13 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-lost-09.jpg', '78d086c07ad6e599'),
  makePost('seed-lost-10', 'u-lost', PostType.LOST, '丢了一个黑色无线鼠标',
    '黑色无线鼠标，滚轮上有点磨白，在快递站取件时放在台面上忘了拿。',
    '数码', NOW - (12 * DAY), PARCEL, 12 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-lost-10.jpg', '30ccc4621f337c6e'),
  makePost('seed-found-01', 'u-found', PostType.FOUND, '捡到一个白色充电器',
    '图书馆一楼大厅捡到一个白色充电头，连着一根黑色数据线，先放在值班台。',
    '数码', NOW - (1 * DAY + 1 * HOUR), LIBRARY, 1 * DAY + 1 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-found-01.jpg', '31fac618d94f6262'),
  makePost('seed-found-02', 'u-found', PostType.FOUND, '捡到黑色皮带手表',
    '二食堂二楼餐桌上捡到一块黑色皮表带手表，银色表壳，黑色表盘。',
    '其他', NOW - (2 * DAY + 2 * HOUR), CANTEEN_2, 2 * DAY + 2 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-found-02.jpg', '66a49d5988cf36a4'),
  makePost('seed-found-03', 'u-found', PostType.FOUND, '捡到米白色保温杯',
    '体育馆看台座位下捡到一个米白色保温杯，杯身印着 ASD 三个字母。',
    '水杯', NOW - (3 * DAY + 1 * HOUR), GYM, 3 * DAY + 1 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-found-03.jpg', '1cf343b84f8cf038'),
  makePost('seed-found-04', 'u-found', PostType.FOUND, '捡到一个银色耳机盒',
    '图书馆三楼窗口座位捡到一个银色华为耳机盒，盒盖有轻微划痕。',
    '数码', NOW - (4 * DAY + 2 * HOUR), LIBRARY, 4 * DAY + 2 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-found-04.jpg', '32c96c19639ccf31'),
  makePost('seed-found-05', 'u-found', PostType.FOUND, '捡到一支青色签字笔',
    '实验楼二楼教室课桌上捡到一支青色按动签字笔，笔夹银色，笔杆上有字。',
    '其他', NOW - (5 * DAY + 1 * HOUR), LAB, 5 * DAY + 1 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-found-05.jpg', '2dd702942dedd524'),
  makePost('seed-found-06', 'u-found', PostType.FOUND, '捡到一把黑色雨伞',
    '教学楼A一楼大厅门口捡到一把黑色三折伞，直柄，伞面有白色小标志。',
    '雨伞', NOW - (6 * DAY + 2 * HOUR), TEACHING_A, 6 * DAY + 2 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-found-06.jpg', '75d5d4190928afc6'),
  makePost('seed-found-07', 'u-found', PostType.FOUND, '捡到一个黑色铁盒',
    '宿舍区楼下花坛边捡到一个黑色方形小铁盒，盒盖有白色英文印字。',
    '其他', NOW - (7 * DAY + 1 * HOUR), DORM, 7 * DAY + 1 * HOUR - 30 * MINUTE,
    'rawfile:photo/seed-found-07.jpg', '744683f0ecd670c3'),
  makePost('seed-found-08', 'u-found', PostType.FOUND, '捡到一个白色无线鼠标',
    '实验楼机房捡到一个白色无线鼠标，外观干净，放在值班室。',
    '数码', NOW - (9 * DAY), LAB, 9 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-found-08.jpg', '0dff5a6018e05fc2'),
  makePost('seed-found-09', 'u-found', PostType.FOUND, '捡到一把黑色长柄雨伞',
    '快递站门口捡到一把黑色长柄雨伞，伞柄是弯钩形，伞面较旧。',
    '雨伞', NOW - (12 * DAY), PARCEL, 12 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-found-09.jpg', '3ab4f562a0c48da7'),
  makePost('seed-found-10', 'u-found', PostType.FOUND, '捡到一把青色印花雨伞',
    '保卫处门口捡到一把青色印花折叠伞，伞面是绿色植物花纹。',
    '雨伞', NOW - (13 * DAY), SECURITY, 13 * DAY - 30 * MINUTE,
    'rawfile:photo/seed-found-10.jpg', '3f12858d80476eeb'),
];
