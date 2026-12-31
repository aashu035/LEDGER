import { readFileSync, writeFileSync } from 'node:fs';
import { createHash, createDecipheriv } from 'node:crypto';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const base = dirname(fileURLToPath(import.meta.url));
const expected = 'c13199a8ee78eccce37cb7e8099711bcc43d7a5421dfaed6d6f8be4cfdc6db5d';
try {
  if (!process.argv[2]) throw Error('Usage: node restore.mjs <path-to-key-file> [output.zip]');
  const key = readFileSync(process.argv[2], 'utf8').trim();
  if (!/^[0-9a-f]{64}$/i.test(key)) throw Error('Expected a 32-byte hexadecimal key file.');
  const data = Buffer.concat(['01','02','03','04'].map(n =>
    readFileSync(resolve(base, 'archive', 'desktop-' + n + '.bin'))));
  const decipher = createDecipheriv('aes-256-gcm', Buffer.from(key, 'hex'), data.subarray(0,12));
  decipher.setAuthTag(data.subarray(-16));
  const zip = Buffer.concat([decipher.update(data.subarray(12,-16)), decipher.final()]);
  if (createHash('sha256').update(zip).digest('hex') !== expected) throw Error('ZIP checksum mismatch.');
  const out = resolve(process.argv[3] || resolve(base, '..', 'LEDGER-Desktop.zip'));
  writeFileSync(out, zip, {flag:'wx', mode:0o600});
  console.log('Verified ZIP written to', out);
} catch (error) {
  console.error('Restore failed.', error.message);
  process.exitCode = 1;
}
