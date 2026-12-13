import { openSync, readSync, closeSync, lstatSync, existsSync } from 'node:fs';

const asar = 'C:\\Users\\qiugo\\AppData\\Local\\Programs\\DeepSeek Harness\\resources\\app.asar';
const fd = openSync(asar, 'r');
const b = Buffer.alloc(16);
readSync(fd, b, 0, 16, 0);
const n = b.readUInt32LE(12);
const hb = Buffer.alloc(n);
readSync(fd, hb, 0, n, 16);
closeSync(fd);
const header = JSON.parse(hb.toString('utf8').replace(/\0+$/, ''));

const rows = [];
function walk(node, prefix) {
  if (!node || !node.files) return;
  for (const [name, info] of Object.entries(node.files)) {
    const rel = prefix ? `${prefix}/${name}` : name;
    if (info.files) { walk(info, rel); continue; }
    if (info.unpacked === true) {
      const ext = `${asar}.unpacked\\${rel.replace(/\//g, '\\')}`;
      let diskSize = null;
      let isFile = false;
      try { const st = lstatSync(ext); diskSize = st.size; isFile = st.isFile(); } catch { diskSize = 'MISSING'; }
      rows.push({ rel, headerSize: info.size, diskSize, isFile, match: info.size === diskSize });
    }
  }
}
walk(header, '');
console.log('unpacked entries:', rows.length);
const bad = rows.filter((r) => !r.match);
console.log('mismatched:', bad.length);
for (const r of bad) console.log(`  ${r.rel}  header=${r.headerSize} disk=${r.diskSize} isFile=${r.isFile}`);
const missingExt = rows.filter((r) => r.diskSize === 'MISSING');
console.log('missing external:', missingExt.length);
for (const r of missingExt.slice(0, 10)) console.log('  MISSING', r.rel);
console.log('\nsample matched:', rows.filter((r) => r.match).slice(0, 3));
