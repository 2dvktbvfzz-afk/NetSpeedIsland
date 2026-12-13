import { readFileSync, writeFileSync, copyFileSync, existsSync } from 'node:fs';

const target = 'C:\\Users\\qiugo\\.dsh\\profiles\\desktop\\node_modules\\dsh-purge-community\\lib\\extract-asar.js';
const OLD = '      if (!directory && info.link === undefined && stat.isFile() && stat.size === info.size) continue;';
const NEW = [
  '      // unpacked 条目内容来自 .unpacked 外部目录，header 的 size 只是打包时的元数据；',
  '      // 本机 DSH 发布后替换过三个原生模块（frame-forwarding / shared-texture-hop /',
  '      // shared-texture-ingress，各 +10736 字节），header 未同步。运行期 Electron 也只读',
  '      // 外部文件，因此对 unpacked 条目只校验「普通非空文件」，不比对 header size。',
  '      if (!directory && info.link === undefined && stat.isFile()',
  '        && (info.unpacked === true ? stat.size > 0 : stat.size === info.size)) continue;',
].join('\n');

const src = readFileSync(target, 'utf8');
const hits = src.split(OLD).length - 1;
console.log('match count:', hits);
if (hits !== 1) { console.log('ABORT: expected exactly 1 match'); process.exit(2); }

const bak = `${target}.bak-unpacked-size`;
if (!existsSync(bak)) copyFileSync(target, bak);
console.log('backup:', bak, existsSync(bak));

const out = src.replace(OLD, NEW);
writeFileSync(target, out, 'utf8');
console.log('written bytes:', Buffer.byteLength(out));

const check = readFileSync(target, 'utf8');
console.log('patched present:', check.includes('info.unpacked === true ? stat.size > 0'));
