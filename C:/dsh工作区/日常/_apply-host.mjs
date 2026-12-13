process.env.DSH_SURFACE = 'desktop';
process.env.DSH_DESKTOP_INSTALL = 'C:\\Users\\qiugo\\AppData\\Local\\Programs\\DeepSeek Harness';

const core = await import('file:///C:/Users/qiugo/.dsh/profiles/desktop/node_modules/dsh-purge-community/lib/core.js');

const t0 = Date.now();
const step = (m) => console.log(`[${((Date.now() - t0) / 1000).toFixed(1)}s] ${m}`);

try {
  step('sealedAsarHandoff probe');
  const h = core.sealedAsarHandoff();
  step('handoff: ' + JSON.stringify(h));
  if (!h) { step('ABORT: handoff null'); process.exit(2); }

  step('ensureHostClean start');
  const r = await core.ensureHostClean();
  step('ensureHostClean returned');
  console.log(JSON.stringify(r, null, 2));
  if (!r.ok) process.exitCode = 1;
} catch (e) {
  step('FAILED: ' + (e && e.stack ? e.stack : e));
  process.exitCode = 1;
}
