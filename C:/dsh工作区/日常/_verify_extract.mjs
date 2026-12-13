const lib = 'C:/Users/qiugo/.dsh/profiles/desktop/node_modules/dsh-purge-community/lib/extract-asar.js';
const mod = await import(`file:///${lib}`);

const asar = 'C:\\Users\\qiugo\\AppData\\Local\\Programs\\DeepSeek Harness\\resources\\app.asar';
const dest = 'C:\\dsh工作区\\日常\\_verify\\app';

const t0 = Date.now();
console.log('extracting to side...');
const side = mod.extractAsarToSide(asar, dest);
console.log('staged at:', side.next, `(${Date.now() - t0} ms)`);

console.log('overlaying unpacked externals...');
mod.overlayAsarUnpacked(asar, side.next);
console.log('overlay done', `(${Date.now() - t0} ms)`);

console.log('verifying...');
mod.verifyStagedAsar(asar, side.next);
console.log('VERIFY PASS', `(${Date.now() - t0} ms)`);
console.log('STAGE=' + side.next);
