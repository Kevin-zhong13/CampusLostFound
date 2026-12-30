import assert from 'node:assert/strict';

const HOUR = 3600000;
const DAY = 86400000;

function rad(d) { return d * Math.PI / 180; }
function haversine(lat1, lng1, lat2, lng2) {
  const R = 6371000;
  const dLat = rad(lat2 - lat1);
  const dLng = rad(lng2 - lng1);
  const a = Math.sin(dLat / 2) ** 2 + Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}
function normalize(text) {
  return text.toLowerCase().replace(/[\s，。！？、；：""''（）()【】\[\].,!?;:]/g, '');
}
function bigrams(text) {
  const s = normalize(text);
  if (!s) return [];
  if (s.length === 1) return [s];
  const out = [];
  for (let i = 0; i < s.length - 1; i++) out.push(s.slice(i, i + 2));
  return out;
}
function dfOf(corpus) {
  const df = new Map();
  for (const doc of corpus) {
    for (const t of new Set(bigrams(doc))) df.set(t, (df.get(t) ?? 0) + 1);
  }
  return df;
}
function tfidf(tokens, df, n) {
  const tf = new Map();
  for (const t of tokens) tf.set(t, (tf.get(t) ?? 0) + 1);
  const v = new Map();
  for (const [t, c] of tf) v.set(t, c * (Math.log((n + 1) / ((df.get(t) ?? 0) + 1)) + 1));
  return v;
}
function cosine(a, b) {
  let dot = 0;
  for (const [k, v] of a) dot += v * (b.get(k) ?? 0);
  let na = 0, nb = 0;
  for (const v of a.values()) na += v * v;
  for (const v of b.values()) nb += v * v;
  return na && nb ? dot / (Math.sqrt(na) * Math.sqrt(nb)) : 0;
}
function textSimilarity(a, b, corpus = []) {
  const docs = [a, b, ...corpus];
  const df = dfOf(docs);
  return cosine(tfidf(bigrams(a), df, docs.length), tfidf(bigrams(b), df, docs.length));
}
function timeScore(a, b) { return Math.exp(-Math.abs(a - b) / (72 * HOUR)); }
function locationScore(distance) { return Math.exp(-distance / 500); }
function categoryScore(a, b) {
  if (a === b) return 1;
  const group = (c) => ['证件', '钥匙', '雨伞', '水杯'].includes(c) ? '随身' : (['数码', '教材'].includes(c) ? '学习' : c);
  return group(a) === group(b) ? 0.6 : 0;
}
function phashFromGray(gray, size = 32) {
  const coefficients = [];
  for (let u = 0; u < 8; u++) {
    for (let v = 0; v < 8; v++) {
      let sum = 0;
      for (let y = 0; y < size; y++) {
        const cy = Math.cos(((2 * y + 1) * u * Math.PI) / (2 * size));
        for (let x = 0; x < size; x++) {
          const cx = Math.cos(((2 * x + 1) * v * Math.PI) / (2 * size));
          sum += gray[y * size + x] * cx * cy;
        }
      }
      coefficients.push(sum);
    }
  }
  const med = coefficients.slice(1).sort((a, b) => a - b)[31];
  let hex = '';
  for (let i = 0; i < 16; i++) {
    let value = 0;
    for (let j = 0; j < 4; j++) {
      const idx = i * 4 + j;
      value = value * 2 + (idx === 0 ? 0 : (coefficients[idx] > med ? 1 : 0));
    }
    hex += value.toString(16);
  }
  return hex;
}
function hammingHex(a, b) {
  if (!a || !b || a.length !== 16 || b.length !== 16) return 64;
  let d = 0;
  for (let i = 0; i < 16; i++) {
    let x = parseInt(a[i], 16) ^ parseInt(b[i], 16);
    while (x) { d += x & 1; x >>= 1; }
  }
  return d;
}
function transition(current, event) {
  if (current === 'PENDING_MATCH' && event === 'MATCH_FOUND') return 'MATCHED';
  if (current === 'MATCHED' && event === 'BOTH_CONFIRMED') return 'CLAIMING';
  if (current === 'MATCHED' && ['CANCEL', 'TIMEOUT'].includes(event)) return 'CLOSED';
  if (current === 'CLAIMING' && event === 'RETURNED') return 'RETURNED';
  if (current === 'CLAIMING' && ['CANCEL', 'TIMEOUT', 'DISPUTE'].includes(event)) return 'CLOSED';
  if (current === 'RETURNED' && event === 'ARCHIVE') return 'CLOSED';
  return current;
}

let passed = 0;
function test(name, fn) {
  fn();
  passed++;
  console.log(`PASS ${name}`);
}

test('Haversine same point = 0', () => {
  assert.ok(haversine(32.0362, 118.7948, 32.0362, 118.7948) < 0.001);
});
test('Haversine 0.001° latitude is about 111m', () => {
  const d = haversine(32.0000, 118.0000, 32.0010, 118.0000);
  assert.ok(d > 100 && d < 120, `distance=${d}`);
});
test('Chinese character bigrams', () => {
  assert.deepEqual(bigrams('蓝色雨伞'), ['蓝色', '色雨', '雨伞']);
});
test('TF-IDF text similarity is positive for related descriptions', () => {
  const s = textSimilarity('深蓝色折叠伞，伞柄有白色划痕', '深蓝色折叠伞，伞柄有白色划痕');
  assert.ok(s > 0.99, `similarity=${s}`);
});
test('Time and category scores', () => {
  assert.equal(timeScore(1000, 1000), 1);
  assert.equal(categoryScore('雨伞', '雨伞'), 1);
  assert.equal(categoryScore('证件', '钥匙'), 0.6);
  assert.equal(categoryScore('雨伞', '数码'), 0);
});
test('pHash is stable and Hamming distance works', () => {
  const gray = Array.from({ length: 32 * 32 }, (_, i) => (i * 13) % 256);
  const a = phashFromGray(gray);
  const b = phashFromGray(gray);
  assert.equal(a.length, 16);
  assert.equal(hammingHex(a, b), 0);
  const shifted = Array.from({ length: 32 * 32 }, (_, i) => ((i + 7) * 13) % 256);
  assert.ok(hammingHex(a, phashFromGray(shifted)) > 0);
});
test('State machine allows legal transitions and rejects illegal ones', () => {
  assert.equal(transition('PENDING_MATCH', 'MATCH_FOUND'), 'MATCHED');
  assert.equal(transition('MATCHED', 'BOTH_CONFIRMED'), 'CLAIMING');
  assert.equal(transition('CLAIMING', 'RETURNED'), 'RETURNED');
  assert.equal(transition('RETURNED', 'ARCHIVE'), 'CLOSED');
  assert.equal(transition('PENDING_MATCH', 'RETURNED'), 'PENDING_MATCH');
});
test('A close seed pair scores above the 0.60 threshold', () => {
  const now = Date.now();
  const lost = {
    category: '雨伞',
    eventTime: now - 3 * DAY - 4 * HOUR,
    latitude: 32.0362,
    longitude: 118.7948,
    description: '深蓝色折叠伞，伞柄有白色划痕，周三下午在图书馆三楼自习时落在座位旁。'
  };
  const found = {
    category: '雨伞',
    eventTime: now - 2 * DAY - 5 * HOUR,
    latitude: 32.0362,
    longitude: 118.7948,
    description: '深蓝色折叠伞，伞柄有白色划痕，周四上午在图书馆一楼大厅捡到。'
  };
  const distance = haversine(lost.latitude, lost.longitude, found.latitude, found.longitude);
  const text = textSimilarity(lost.description, found.description, [lost.description, found.description]);
  const total = 0.25 * timeScore(lost.eventTime, found.eventTime)
    + 0.25 * locationScore(distance)
    + 0.15 * categoryScore(lost.category, found.category)
    + 0.25 * text;
  assert.ok(total >= 0.60, `score=${total}`);
});

console.log(`\n${passed} core tests passed.`);
