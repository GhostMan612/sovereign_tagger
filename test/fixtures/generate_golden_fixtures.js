// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

// Generates the committed golden backup fixtures for PR-T2D:
//   golden_backup_v1.json  - decrypted v1 envelope (settings/EQ/queue only)
//   golden_backup_v2.json  - decrypted v2 envelope (all four vault stores + manifest)
//   golden_backup_v2.sov2  - the same v2 envelope, encrypted SOV2:P:600000:
//                            (PBKDF2-HMAC-SHA256 600k + AES-256-GCM, tag appended
//                            to the ciphertext exactly as StorageBridge does)
//
// Synthetic data only (SAMPLE ANCESTOR A), throwaway passphrase
// "golden-test-passphrase" - never real user data. The v2 JSON mirrors the
// synthetic state the Dart restore tests seed (hit n1, one vector, one play,
// playlist "New List"), so assertNewStores() applies verbatim.
//
// Salt/IV are derived deterministically from fixed labels so the .sov2 file
// is byte-stable across regenerations. The script round-trips the encryption
// (decrypt + GCM tag check) and asserts the decrypted text is exactly the
// committed v2 JSON before writing anything.
//
// Usage: node test/fixtures/generate_golden_fixtures.js

const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');

const DIR = __dirname;
const PASSPHRASE = 'golden-test-passphrase';
const TIMESTAMP = '2026-12-06T00:00:00Z';
const MAX_FIXTURE_BYTES = 50 * 1024;

const settings = {
  acr_host: 'new-host',
  crossfade_duration: 3.0,
  gapless_enabled: true,
  accent_color: 0xFF445566,
  fx_backdrop_enabled: true,
  fx_backdrop_intensity: 1.2,
  genius_key: 'new-genius',
};
const eqPresets = { band_0: 2.5, band_3: 0.0 };
const persistQueue = { paths: ['/new.mp3'], index: 1, positionMs: 5000 };

const sentinelHit = {
  id: 'n1',
  uri: 'content://media/external/audio/media/n1',
  path: '/music/a.mp3',
  size: 1024,
  dateAdded: 1700000000,
  displayName: 'Track n1.mp3',
  expectedName: '01 - Sample Artist \u00b7 Track n1.mp3',
  issues: ['MISSING_TITLE'],
  severity: 'medium',
  tagSnapshot: {
    TITLE: 'Track n1',
    ARTIST: 'Sample Artist',
    ALBUM_ARTIST: '',
    ALBUM: '',
    TRACK: '',
    YEAR: '',
    GENRE: '',
    LYRICS: '',
    ARTWORK: false,
  },
  evidence: {},
  status: 'open',
  statusReason: '',
  firstSeen: '2026-12-04T00:00:00Z',
  lastSeen: '2026-12-04T00:00:00Z',
  scanId: 'scan-1',
};

const sentinelStore = JSON.stringify(
  {
    schemaVersion: 1,
    scanId: 'scan-1',
    generatedAt: TIMESTAMP,
    hits: [sentinelHit],
    progress: null,
  },
  null,
  2,
);

function vectorBin(count) {
  const dims = 256;
  const snip = Buffer.from('sample', 'utf8');
  const pathBytes = Buffer.from('/sample/reference-1.flac', 'utf8');
  const recordLen = 2 + pathBytes.length + 2 + snip.length + 12 + dims * 4;
  const total = 20 + count * recordLen;
  const buf = Buffer.alloc(total);
  buf.writeUInt32LE(0x47564543, 0);
  buf.writeUInt32LE(1, 4);
  buf.writeUInt32LE(1, 8);
  buf.writeUInt32LE(dims, 12);
  buf.writeUInt32LE(count, 16);
  let offset = 20;
  for (let i = 0; i < count; i++) {
    const p = Buffer.from(`/sample/reference-${i + 1}.flac`, 'utf8');
    buf.writeUInt16LE(p.length, offset);
    offset += 2;
    p.copy(buf, offset);
    offset += p.length;
    buf.writeUInt16LE(snip.length, offset);
    offset += 2;
    snip.copy(buf, offset);
    offset += snip.length;
    buf.writeBigInt64LE(123456789n, offset);
    offset += 8;
    buf.writeUInt32LE(42, offset);
    offset += 4;
    for (let d = 0; d < dims; d++) {
      buf.writeFloatLE(d === 0 ? 1.0 : 0.0, offset);
      offset += 4;
    }
  }
  return buf;
}

const ghostVectorsB64 = vectorBin(1).toString('base64');

const ghostMemory = JSON.stringify({
  schemaVersion: 1,
  history: [
    {
      path: '/music/new.mp3',
      title: 'Test /music/new.mp3',
      artist: 'SAMPLE ANCESTOR A',
      playedAtMs: 1700000000000,
    },
  ],
  artistCounts: { 'SAMPLE ANCESTOR A': 1 },
  nameFixes: {},
  lastSentinelSummary: '',
});

const library = JSON.stringify({
  schemaVersion: 1,
  playlists: [
    {
      id: 'golden-new-list',
      name: 'New List',
      paths: ['/music/new.mp3'],
      created: 1700000000000,
    },
  ],
  favorites: ['/music/new.mp3'],
  recent: [],
});

function storeDigest(value) {
  const bytes = Buffer.from(value, 'utf8');
  return {
    bytes: bytes.length,
    sha256: crypto.createHash('sha256').update(bytes).digest('hex'),
  };
}

const v1 = {
  version: 1,
  timestamp: TIMESTAMP,
  settings,
  eq_presets: eqPresets,
  playlists: { persist_queue: persistQueue },
};

const v2Stores = {
  sentinel_store: sentinelStore,
  ghost_vectors_b64: ghostVectorsB64,
  ghost_memory: ghostMemory,
  library,
};

const v2 = {
  version: 2,
  timestamp: TIMESTAMP,
  settings,
  eq_presets: eqPresets,
  playlists: { persist_queue: persistQueue },
  ...v2Stores,
  manifest: {
    format_version: 1,
    app_version: '1.0.0-golden',
    created_at: TIMESTAMP,
    stores: {
      sentinel_store: storeDigest(sentinelStore),
      ghost_vectors_b64: storeDigest(ghostVectorsB64),
      ghost_memory: storeDigest(ghostMemory),
      library: storeDigest(library),
    },
  },
};

const v1Json = JSON.stringify(v1, null, 2) + '\n';
const v2Json = JSON.stringify(v2, null, 2) + '\n';

const salt = crypto.createHash('sha256').update('golden-salt').digest().subarray(0, 16);
const iv = crypto.createHash('sha256').update('golden-iv').digest().subarray(0, 12);
const key = crypto.pbkdf2Sync(PASSPHRASE, salt, 600000, 32, 'sha256');
const cipher = crypto.createCipheriv('aes-256-gcm', key, iv);
const cipherText = Buffer.concat([
  cipher.update(Buffer.from(v2Json, 'utf8')),
  cipher.final(),
  cipher.getAuthTag(),
]);
const sov2 = [
  'SOV2',
  'P',
  '600000',
  salt.toString('base64'),
  iv.toString('base64'),
  cipherText.toString('base64'),
].join(':');

const decipher = crypto.createDecipheriv('aes-256-gcm', key, iv);
decipher.setAuthTag(cipherText.subarray(cipherText.length - 16));
const roundTripped = Buffer.concat([
  decipher.update(cipherText.subarray(0, cipherText.length - 16)),
  decipher.final(),
]).toString('utf8');
if (roundTripped !== v2Json) {
  throw new Error('Round-trip mismatch: decrypted .sov2 is not the v2 JSON');
}

const files = [
  ['golden_backup_v1.json', v1Json],
  ['golden_backup_v2.json', v2Json],
  ['golden_backup_v2.sov2', sov2],
];
for (const [name, content] of files) {
  const bytes = Buffer.byteLength(content, 'utf8');
  if (bytes >= MAX_FIXTURE_BYTES) {
    throw new Error(`${name} is ${bytes} bytes, over the 50 KB fixture cap`);
  }
  fs.writeFileSync(path.join(DIR, name), content, 'utf8');
  console.log(`${name}: ${bytes} bytes`);
}
console.log('Golden fixtures written. Passphrase: golden-test-passphrase');
