import { readFileSync, writeFileSync } from 'node:fs';

const target = 'C:\\Users\\qiugo\\.dsh\\profiles\\desktop\\node_modules\\dsh-purge-community\\lib\\extract-asar.js';
const OLD = `      if (!directory && info.link === undefined && stat.isFile()
        && (info.unpacked === true ? stat.size > 0 : stat.size === info.size)) continue;`;
const NEW = `      if (!directory && info.link === undefined && stat.isFile()
        && (info.unpacked === true || stat.size === info.size)) continue;`;

const src = readFileSync(target, 'utf8');
const hits = src.split(OLD).length - 1;
console.log('match count:', hits);
if (hits === 1) {
  writeFileSync(target, src.replace(OLD, NEW), 'utf8');
  console.log('rewritten');
} else if (src.includes('info.unpacked === true || stat.size === info.size')) {
  console.log('already correct');
} else {
  console.log('ABORT');
  process.exit(2);
}

const asar = 'C:\\Users\\qiugo\\AppData\\Local\\Programs\\DeepSeek Harness\\resources\\app.asar';
const stage = 'C:\\dsh工作区\\日常\\_verify\\app.dshpurge-next';
const mod = await import(`file:///${target.replace(/\\/g, '/')}?v=${Date.now()}`);
mod.verifyStagedAsar(asar, stage);
console.log('VERIFY PASS on staged tree');
