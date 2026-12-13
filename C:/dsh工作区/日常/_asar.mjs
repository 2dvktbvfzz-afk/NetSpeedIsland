import { openSync, readSync, closeSync, lstatSync, readlinkSync, existsSync, statSync } from 'node:fs';

const asar = 'C:\\Users\\qiugo\\AppData\\Local\\Programs\\DeepSeek Harness\\resources\\app.asar';
const fd = openSync(asar, 'r');
const b = Buffer.alloc(16);
readSync(fd, b, 0, 16, 0);
const headerStringSize = b.readUInt32LE(12);
const hb = Buffer.alloc(headerStringSize);
readSync(fd, hb, 0, headerStringSize, 16);
closeSync(fd);
const header = JSON.parse(hb.toString('utf8').replace(/\0+$/, ''));

const pathParts = ['lib', 'native', 'win32-x64', 'frame-forwarding.node'];
let node = header;
for (const p of pathParts) {
  node = node?.files?.[p];
  if (!node) { console.log('NOT FOUND at', p); break; }
}
console.log('ENTRY JSON:', JSON.stringify(node));

// walk raw to see how parents mark unpacked
let cur = header;
for (const p of pathParts.slice(0, -1)) {
  cur = cur.files[p];
  console.log(`parent ${p}:`, JSON.stringify({ files: Object.keys(cur.files || {}).length, unpacked: cur.unpacked }));
}

const ext = `${asar}.unpacked\\lib\\native\\win32-x64\\frame-forwarding.node`;
console.log('\nexternal exists:', existsSync(ext));
if (existsSync(ext)) {
  const st = lstatSync(ext);
  console.log('external lstat: isFile=%s isSymbolicLink=%s isLink? size=%d', st.isFile(), st.isSymbolicLink(), st.size);
  if (st.isSymbolicLink()) console.log('link ->', readlinkSync(ext));
}

const res = 'C:\\Users\\qiugo\\AppData\\Local\\Programs\\DeepSeek Harness\\resources';
for (const name of ['app.dshpurge-next', 'app.dshpurge-recover.json']) {
  const p = `${res}\\${name}`;
  console.log(`\n${name}: exists=${existsSync(p)}`);
  if (existsSync(p)) { try { console.log('  stat:', JSON.stringify(statSync(p)) .slice(0,200)); } catch {} }
}
