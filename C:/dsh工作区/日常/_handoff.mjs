process.env.DSH_SURFACE = 'desktop';
process.env.DSH_DESKTOP_INSTALL = 'C:\\Users\\qiugo\\AppData\\Local\\Programs\\DeepSeek Harness';

const core = await import('file:///C:/Users/qiugo/.dsh/profiles/desktop/node_modules/dsh-purge-community/lib/core.js');
const wh = await import('file:///C:/Users/qiugo/.dsh/profiles/desktop/node_modules/dsh-purge-community/lib/windows-asar-handoff.js');

const h = core.sealedAsarHandoff();
console.log('handoff:', JSON.stringify(h));
if (!h) process.exit(2);

const r = core.scheduleSealedDesktopRestart(h);
console.log('schedule result:', JSON.stringify(r, null, 2));

await new Promise((res) => setTimeout(res, 4000));
console.log('state:', JSON.stringify(wh.readWindowsAsarHandoff(h.asar), null, 2));
