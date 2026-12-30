/**
 * 种子数据匹配校验（逻辑层，不需要真机）
 *
 * 目的：验证 SeedData.ets 里那 20 条带真实照片的帖子（7 对 + 6 条干扰），
 *       按 MatchEngine 的真实参数与流程，是否真能产出 7 对匹配、干扰项全部不匹配；
 *       同时校验 pHash 图片因子是否参与了打分（与 MatchEngine 一致）。
 *
 * 说明：本脚本直接解析 SeedData.ets 源码里的原始数据（不手工抄写），
 *       算法部分是按 MatchEngine / TextUtil / GeoUtil / MatchService 的
 *       公式与顺序复写的 JS 版本（ArkTS 不能在 Node 里直接 import）。
 *       所以它验证的是“数据 + 参数 + 流程”是否成立，不替代真机测试。
 *
 * 运行：node tests/seed_match_check.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SEED_FILE = path.join(HERE, '..', 'entry', 'src', 'main', 'ets', 'data', 'SeedData.ets');

/* ---------- 1. 从 SeedData.ets 解析数据 ---------- */

const source = fs.readFileSync(SEED_FILE, 'utf8');

const locations = new Map();
for (const m of source.matchAll(/const\s+(\w+)\s*:\s*CampusLocation\s*=\s*new CampusLocation\('([^']+)',\s*([\d.]+),\s*([\d.]+)\)/g)) {
  locations.set(m[1], { name: m[2], lat: Number(m[3]), lng: Number(m[4]) });
}

// 按顶层逗号切分 makePost(...) 的参数，忽略字符串里的逗号
function splitArgs(text) {
  const args = [];
  let depth = 0;
  let quote = false;
  let buf = '';
  for (const ch of text) {
    if (ch === "'") quote = !quote;
    if (!quote && (ch === '(' || ch === '[')) depth++;
    if (!quote && (ch === ')' || ch === ']')) depth--;
    if (!quote && ch === ',' && depth === 0) { args.push(buf.trim()); buf = ''; continue; }
    buf += ch;
  }
  if (buf.trim()) args.push(buf.trim());
  return args;
}

function evalNumber(expr) {
  const cleaned = expr.replace(/\bNOW\b/g, String(NOW))
    .replace(/\bDAY\b/g, String(DAY))
    .replace(/\bHOUR\b/g, String(HOUR))
    .replace(/\bMINUTE\b/g, String(MINUTE));
  if (!/^[0-9+\-*/(). ]+$/.test(cleaned)) throw new Error('无法安全求值: ' + expr);
  return Function('"use strict";return (' + cleaned + ')')();
}

const NOW = Date.now();
const MINUTE = 60000;
const HOUR = 3600000;
const DAY = 86400000;

// 只认真正被调用的 makePost('...')，跳过 function makePost(...) 定义
function makePostArgs(text) {
  const calls = [];
  const marker = "makePost('";
  let from = 0;
  while (true) {
    const i = text.indexOf(marker, from);
    if (i < 0) break;
    const open = text.indexOf('(', i);
    let depth = 0;
    let quote = false;
    let j = open;
    for (; j < text.length; j++) {
      const ch = text[j];
      if (ch === "'") { quote = !quote; continue; }
      if (quote) continue;
      if (ch === '(') depth++;
      else if (ch === ')') { depth--; if (depth === 0) break; }
    }
    calls.push(text.slice(open + 1, j));
    from = j + 1;
  }
  return calls;
}

const posts = [];
for (const callText of makePostArgs(source)) {
  const a = splitArgs(callText);
  if (a.length < 11) continue;
  const locName = a[7];
  const loc = locations.get(locName);
  if (!loc) throw new Error('未知地点常量: ' + locName);
  posts.push({
    id: a[0].slice(1, -1),
    userId: a[1].slice(1, -1),
    type: a[2].replace('PostType.', ''),
    title: a[3].slice(1, -1),
    description: a[4].slice(1, -1),
    category: a[5].slice(1, -1),
    eventTime: evalNumber(a[6]),
    locationName: loc.name,
    latitude: loc.lat,
    longitude: loc.lng,
    imagePath: a[9].slice(1, -1),
    phash: a[10].slice(1, -1),
    status: 'PENDING_MATCH'
  });
}

/* ---------- 2. 复写算法（参数取自 MatchEngine.ets / TextUtil.ets / GeoUtil.ets） ---------- */

const WEIGHTS = [0.25, 0.25, 0.15, 0.25, 0.10];
const THRESHOLD = 0.60;
const MAX_TIME_DIFF = 14 * DAY;
const MAX_DISTANCE = 3000;

const rad = (d) => d * Math.PI / 180;
function haversine(lat1, lng1, lat2, lng2) {
  const R = 6371000;
  const dLat = rad(lat2 - lat1);
  const dLng = rad(lng2 - lng1);
  const a = Math.sin(dLat / 2) ** 2 + Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

const normalize = (t) => t.toLowerCase().replace(/[\s，。！？、；：""''（）()【】\[\].,!?;:]/g, '');
function bigrams(text) {
  const s = normalize(text);
  if (!s) return [];
  if (s.length === 1) return [s];
  const out = [];
  for (let i = 0; i < s.length - 1; i++) out.push(s.slice(i, i + 2));
  return out;
}
const termFreq = (tokens) => {
  const tf = new Map();
  for (const t of tokens) tf.set(t, (tf.get(t) ?? 0) + 1);
  return tf;
};
const docFreq = (corpus) => {
  const df = new Map();
  for (const doc of corpus) for (const t of new Set(bigrams(doc))) df.set(t, (df.get(t) ?? 0) + 1);
  return df;
};
const tfidf = (tokens, df, n) => {
  const v = new Map();
  for (const [t, c] of termFreq(tokens)) v.set(t, c * (Math.log((n + 1) / ((df.get(t) ?? 0) + 1)) + 1));
  return v;
};
const cosine = (a, b) => {
  if (!a.size || !b.size) return 0;
  let dot = 0;
  for (const [k, v] of a) dot += v * (b.get(k) ?? 0);
  let na = 0, nb = 0;
  for (const v of a.values()) na += v * v;
  for (const v of b.values()) nb += v * v;
  return na && nb ? dot / (Math.sqrt(na) * Math.sqrt(nb)) : 0;
};
function textSimilarity(a, b, extraCorpus) {
  if (!a && !b) return 0.5;
  if (!a || !b) return 0.3;
  const corpus = [a, b, ...extraCorpus];
  const df = docFreq(corpus);
  return cosine(tfidf(bigrams(a), df, corpus.length), tfidf(bigrams(b), df, corpus.length));
}

const categoryGroup = (c) => {
  if (['证件', '钥匙', '雨伞', '水杯'].includes(c)) return '随身物品';
  if (['数码', '教材'].includes(c)) return '学习数码';
  if (c === '衣物') return '衣物';
  return '其他';
};
const timeScore = (a, b) => Math.exp(-Math.abs(a.eventTime - b.eventTime) / (72 * HOUR));
const locationScore = (a, b) => Math.exp(-haversine(a.latitude, a.longitude, b.latitude, b.longitude) / 500);
const categoryScore = (a, b) => (a.category === b.category ? 1 : (categoryGroup(a.category) === categoryGroup(b.category) ? 0.6 : 0));

function canBeCandidate(a, b) {
  if (a.type === b.type) return false;
  if (Math.abs(a.eventTime - b.eventTime) > MAX_TIME_DIFF) return false;
  if (haversine(a.latitude, a.longitude, b.latitude, b.longitude) > MAX_DISTANCE) return false;
  return a.category === b.category || categoryGroup(a.category) === categoryGroup(b.category);
}

const hammingHex = (x, y) => {
  let d = 0;
  for (let i = 0; i < 16; i++) {
    let v = parseInt(x[i], 16) ^ parseInt(y[i], 16);
    while (v) { d += v & 1; v >>= 1; }
  }
  return d;
};
const imageSimilarity = (a, b) => {
  if (!a.phash || !b.phash) return -1;
  return 1 - hammingHex(a.phash, b.phash) / 64;
};

function score(a, b, corpus) {
  const imgScore = imageSimilarity(a, b);
  const factors = [
    { key: 'time', label: '时间邻近', score: timeScore(a, b), weight: WEIGHTS[0], used: true },
    { key: 'location', label: '地点距离', score: locationScore(a, b), weight: WEIGHTS[1], used: true },
    { key: 'category', label: '品类一致', score: categoryScore(a, b), weight: WEIGHTS[2], used: true },
    { key: 'text', label: '描述相似', score: textSimilarity(a.description, b.description, corpus), weight: WEIGHTS[3], used: true },
    { key: 'image', label: '图片相似', score: imgScore, weight: WEIGHTS[4], used: imgScore >= 0 }
  ];
  let total = 0, usedWeight = 0;
  for (const f of factors) if (f.used) { total += f.score * f.weight; usedWeight += f.weight; }
  return { total: usedWeight > 0 ? total / usedWeight : 0, factors };
}

/* ---------- 3. 按 MatchService.generateForPost 的流程跑一遍 ---------- */

function generateForPost(current, allPosts) {
  const opposite = current.type === 'LOST' ? 'FOUND' : 'LOST';
  const candidates = allPosts.filter((p) => p.type === opposite && p.status === 'PENDING_MATCH');
  const valid = candidates.filter((c) => c.id !== current.id && canBeCandidate(current, c));
  const corpus = [current.description, ...valid.map((c) => c.description)];
  const hits = [];
  for (const c of valid) {
    const r = score(current, c, corpus);
    if (r.total >= THRESHOLD) hits.push({ post: c, ...r });
  }
  hits.sort((x, y) => y.total - x.total);
  return hits;
}

console.log(`种子数据：${posts.length} 条帖子（失物 ${posts.filter((p) => p.type === 'LOST').length} / 招领 ${posts.filter((p) => p.type === 'FOUND').length}）`);
console.log(`参数：阈值 ${THRESHOLD}，时间窗 ${MAX_TIME_DIFF / DAY} 天，距离窗 ${MAX_DISTANCE} m，图片因子按 pHash 计算\n`);

const expectedPair = (id) => {
  const n = Number(id.slice(-2));
  return n <= 7 ? `seed-found-${String(n).padStart(2, '0')}` : null;
};

let totalMatches = 0;
let pairsOk = 0;
let exact = 0;
let distractOk = 0;
const rows = [];
for (const lost of posts.filter((p) => p.type === 'LOST')) {
  const hits = generateForPost(lost, posts);
  totalMatches += hits.length;
  const expected = expectedPair(lost.id);
  const row = { lost, hits, expected };
  if (expected) {
    row.hit = hits.find((h) => h.post.id === expected);
    if (row.hit) pairsOk++;
    if (hits.length === 1 && hits[0].post.id === expected) exact++;
  } else if (hits.length === 0) {
    distractOk++;
  }
  rows.push(row);
}

for (const row of rows) {
  const best = row.hits[0];
  const bestText = best ? `${best.post.id} ${(best.total * 100).toFixed(1)}%` : '无';
  if (row.expected) {
    const expectedScore = row.hit ? row.hit.total.toFixed(3) : '—';
    const ok = row.hit && row.hits.length === 1;
    console.log(`${ok ? 'OK  ' : 'CHECK'} ${row.lost.id} 期望 ${row.expected} 得分 ${expectedScore}  | 最高候选 ${bestText}  | 候选数 ${row.hits.length}`);
  } else {
    console.log(`DIST ${row.lost.id}（干扰项） 期望无匹配  | 最高候选 ${bestText}  | 候选数 ${row.hits.length}`);
  }
}

// 反向：从招领帖出发再检查一遍
let reverseBad = 0;
for (const found of posts.filter((p) => p.type === 'FOUND')) {
  const n = Number(found.id.slice(-2));
  const expectedLost = n <= 7 ? `seed-lost-${String(n).padStart(2, '0')}` : null;
  const hits = generateForPost(found, posts);
  if (expectedLost) {
    if (!(hits.length === 1 && hits[0].post.id === expectedLost)) reverseBad++;
  } else if (hits.length !== 0) {
    reverseBad++;
  }
}

console.log(`\n匹配记录总数：${totalMatches}；成对命中：${pairsOk}/7；干扰项无匹配：${distractOk}/3；仅命中期望一对：${exact}/7；反向检查异常：${reverseBad}`);

// 演示脚本里使用的那一对（黑色雨伞）
const demoLost = posts.find((p) => p.title === '丢了一把黑色雨伞');
const demoFound = posts.find((p) => p.title === '捡到一把黑色雨伞');
assert.ok(demoLost && demoFound, '演示用的两个帖子应在种子数据中');
const demoHits = generateForPost(demoLost, posts);
const demoHit = demoHits.find((h) => h.post.id === demoFound.id);
console.log(`\n演示对：${demoLost.title} ↔ ${demoFound.title}`);
if (demoHit) {
  console.log(`  总分 ${(demoHit.total * 100).toFixed(1)}%（阈值 60%）`);
  for (const f of demoHit.factors) {
    console.log(`    ${f.label.padEnd(4, '　')} ${f.used ? (f.score * 100).toFixed(1) + '%' : '未参与'}  权重 ${f.weight}`);
  }
} else {
  console.log('  未达到阈值');
}

/* ---------- 4. 断言 ---------- */
assert.ok(posts.length === 20, `种子帖子应为 20 条，实际 ${posts.length}`);
assert.ok(pairsOk === 7, `应有 7 对成对匹配，实际 ${pairsOk}`);
assert.ok(distractOk === 3, `应有 3 条寻物干扰项无匹配，实际 ${distractOk}`);
assert.ok(exact === 7, `7 对正例应只命中期望的一对，实际 ${exact}`);
assert.ok(reverseBad === 0, `反向检查应无异常，实际 ${reverseBad}`);
assert.ok(demoHit, '演示对必须达到 0.60 阈值');
const demoImg = demoHit ? demoHit.factors.find((f) => f.key === 'image') : null;
assert.ok(demoImg && demoImg.used && demoImg.score > 0, '图片因子应参与打分');
assert.ok(posts.every((p) => /^rawfile:photo\/seed-(lost|found)-\d{2}\.jpg$/.test(p.imagePath)), '每条种子帖都应带 rawfile 图片');
assert.ok(posts.every((p) => /^[0-9a-f]{16}$/.test(p.phash)), '每条种子帖都应有 16 位 pHash');
assert.equal(bigrams('黑色雨伞').join('|'), '黑色|色雨|雨伞');

const users = [...source.matchAll(/id: '(u-[a-z]+)'/g)].map((m) => m[1]);
assert.equal(users.length, 3, `种子账号应为 3 个，实际 ${users.length}`);

console.log('\n全部断言通过：20 条带照片种子、7 对匹配、3 条干扰项无匹配、图片因子参与、3 个账号。');
