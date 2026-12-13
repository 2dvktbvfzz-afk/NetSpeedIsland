import { openSync, readSync, closeSync, lstatSync, readlinkSync, existsSync, readFileSync } from 'node:fs';

const asar = 'C:\\Users\\qiugo\\AppData\\Local\\Programs\\DeepSeek Harness\\resources\\app.asar';
const fd = openSync(asar, 'r');
const b = Buffer.alloc(16);
readSync(fd, b, 0, 16, 0);
const n = b.readUInt32LE(12);
const hb = Buffer.alloc(n);
readSync(fd, hb, 0, n, 16);
closeSync(fd);
const header = JSON.parse(hb.toString('utf8').replace(/\0+$/, ''));

const rel = 'dsh/node_modules/koffi/doc/unions.md';
let node = header;
for (const p of rel.split('/')) {
  node = node?.files?.[p];
  if (!node) { console.log('missing', p); break; }
}
console.log('HEADER ENTRY:', JSON.stringify(node));

const stage = 'C:\\dsh工作区\\日常\\_verify\\app.dshpurge-next\\' + rel.replace(/\//g, '\\');
console.log('stage exists:', existsSync(stage));
if (existsSync(stage)) {
  const st = lstatSync(stage);
  console.log(`stage lstat: isFile=${st.isFile()} isDir=${st.isDirectory()} isSymlink=${st.isSymbolicLink()} size=${st.size}`);
  console.log('delta vs header:', st.size - (node?.size ?? 0));
  if (st.isSymbolicLink()) console.log('link ->', readlinkSync(stage));
  const head = readFileSync(stage).subarray(0, 120).toString('utf8').replace(/\n/g, '\\n');
  console.log('content head:', JSON.stringify(head));
}

// count how many unpacked:false file entries in this dir
const koffiDocs = header.files.dsh.files.node_modules.files.koffi.files.doc.files;
console.log('\nbrothers:', JSON.stringify(Object.fromEntries(Object.entries(koffiDocs).map(([k, v]) => [k, { size: v.size, unpacked: v.unpacked, link: v.link }]))));
