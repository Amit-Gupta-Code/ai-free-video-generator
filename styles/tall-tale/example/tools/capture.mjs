// Frame-exact capture through headless Chrome, Chromium or Edge. No npm packages (Node 22+). Run from the project folder.
//   node tools/capture.mjs check                         boot, list shots + captions, report errors (exit 1 if any)
//   node tools/capture.mjs cues                          write data/cues.json (the sound cues, for tools/mix.py)
//   node tools/capture.mjs sheet review/all.jpg [step=0.5] [cols=9]   contact sheet, a frame every `step` s, time-stamped
//   node tools/capture.mjs frames review/full "1.2,8.4"  full-size JPEGs of those times
//   node tools/capture.mjs video renders/out.mp4 [start end] [--draft]   the film, with data/mix.wav if it exists
//   node tools/capture.mjs preview                       serve the project and print a URL to watch it in a browser
// Frame rate: FPS=24 (env) > script.json "fps" > 30. CHROME=/path/to/browser overrides the browser. PORT=8765 (preview).
import { spawn, spawnSync } from 'node:child_process';
import http from 'node:http';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SCRIPT = (() => { try { return JSON.parse(fs.readFileSync(path.join(ROOT, 'script.json'), 'utf8').replace(/^\uFEFF/, '')); } catch { return {}; } })();
const FPS = +(process.env.FPS || SCRIPT.fps || 30);
const HOME = os.homedir(), PF = process.env.ProgramFiles || 'C:/Program Files', PF86 = process.env['ProgramFiles(x86)'] || 'C:/Program Files (x86)';
const LAD = process.env.LOCALAPPDATA || path.join(HOME, 'AppData/Local');
const CHROME = [process.env.CHROME,
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', path.join(HOME, 'Applications/Google Chrome.app/Contents/MacOS/Google Chrome'),
  '/Applications/Chromium.app/Contents/MacOS/Chromium', '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
  '/usr/bin/google-chrome', '/usr/bin/google-chrome-stable', '/usr/bin/chromium', '/usr/bin/chromium-browser', '/snap/bin/chromium',
  '/usr/bin/microsoft-edge', '/usr/bin/microsoft-edge-stable',
  path.join(PF, 'Google/Chrome/Application/chrome.exe'), path.join(PF86, 'Google/Chrome/Application/chrome.exe'),
  path.join(LAD, 'Google/Chrome/Application/chrome.exe'),
  path.join(PF86, 'Microsoft/Edge/Application/msedge.exe'), path.join(PF, 'Microsoft/Edge/Application/msedge.exe')].find((p) => p && fs.existsSync(p));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const args = process.argv.slice(2), flags = new Set(args.filter((a) => a.startsWith('--')));
const [mode, ...rest] = args.filter((a) => !a.startsWith('--'));
const MODES = ['check', 'cues', 'sheet', 'frames', 'video', 'preview'];
if (!MODES.includes(mode)) {     // the usage is the comment block at the top of this file
  const head = fs.readFileSync(fileURLToPath(import.meta.url), 'utf8').split('\n');
  console.log(head.slice(0, head.findIndex((l) => !l.startsWith('//'))).map((l) => l.replace(/^\/\/ ?/, '')).join('\n'));
  if (mode) console.error(`\nunknown mode '${mode}'`);
  process.exit(mode ? 2 : 0);
}

const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.otf': 'font/otf',
  '.ttf': 'font/ttf', '.woff2': 'font/woff2', '.wav': 'audio/wav', '.mp3': 'audio/mpeg', '.png': 'image/png', '.jpg': 'image/jpeg' };
function serve(port = 0) {
  return new Promise((res, rej) => {
    const srv = http.createServer((req, r) => {
      const u = decodeURIComponent(req.url.split('?')[0]), f = path.join(ROOT, u === '/' ? 'index.html' : u);
      if (!f.startsWith(ROOT) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); r.end(); return; }
      r.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
      fs.createReadStream(f).pipe(r);
    });
    srv.once('error', (e) => { if (e.code === 'EADDRINUSE' && port) srv.listen(0, '127.0.0.1'); else rej(e); });   // busy port → any free one
    srv.once('listening', () => res(srv));
    srv.listen(port, '127.0.0.1');
  });
}

async function openPage(port) {
  if (!CHROME) throw new Error('no Chrome, Chromium or Edge found: install Google Chrome, or set CHROME=/path/to/browser');
  const prof = fs.mkdtempSync(path.join(os.tmpdir(), 'fs-chrome-'));
  const chrome = spawn(CHROME, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${prof}`, '--no-first-run', '--no-default-browser-check',
    '--hide-scrollbars', '--window-size=1080,1920', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader', ...(process.env.SOFTWARE_GL ? ['--use-angle=swiftshader'] : []), ...(process.getuid?.() === 0 ? ['--no-sandbox'] : []), '--disable-background-timer-throttling', '--disable-renderer-backgrounding', 'about:blank'], { stdio: 'ignore' });
  let ws;
  const close = () => { try { ws?.close(); } catch {} chrome.kill('SIGKILL'); setTimeout(() => { try { fs.rmSync(prof, { recursive: true, force: true }); } catch {} }, 300); };
  try {
    let dbg;
    for (let i = 0; i < 200 && !dbg; i++) { try { dbg = fs.readFileSync(path.join(prof, 'DevToolsActivePort'), 'utf8').split('\n')[0].trim(); } catch { await sleep(100); } }
    if (!dbg) throw new Error(`the browser did not start (${CHROME})`);
    const r = await fetch(`http://127.0.0.1:${dbg}/json/new?${encodeURIComponent(`http://127.0.0.1:${port}/index.html?capture=1${process.env.QS || ''}`)}`, { method: 'PUT' });
    const target = await r.json();
    ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((res, rej) => { ws.onopen = res; ws.onerror = rej; });
    let id = 0; const pend = new Map(), logs = [];
    ws.onmessage = (e) => {
      const m = JSON.parse(e.data);
      if (m.id && pend.has(m.id)) { const p = pend.get(m.id); pend.delete(m.id); m.error ? p.rej(new Error(m.error.message)) : p.res(m.result); }
      else if (m.method === 'Runtime.exceptionThrown') logs.push('EXCEPTION ' + (m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text));
      else if (m.method === 'Runtime.consoleAPICalled' && m.params.type === 'error') logs.push('ERROR ' + m.params.args.map((a) => a.value ?? a.description).join(' '));
    };
    const send = (method, params = {}) => new Promise((res, rej) => { const i = ++id; pend.set(i, { res, rej }); ws.send(JSON.stringify({ id: i, method, params })); });
    const ev = async (expr) => { const x = await send('Runtime.evaluate', { expression: expr, returnByValue: true, awaitPromise: true }); if (x.exceptionDetails) throw new Error(x.exceptionDetails.exception?.description || x.exceptionDetails.text); return x.result.value; };
    await send('Runtime.enable');
    for (let i = 0; ; i++) {
      const st = await ev('window.OP ? (OP.bootError ? "ERR:" + OP.bootError : OP.ready) : false').catch(() => false);
      if (st === true) break;
      if (typeof st === 'string') throw new Error('boot failed: ' + st + '\n' + logs.join('\n'));
      if (i > 1200) throw new Error('boot timeout (2 min)\n' + logs.join('\n'));
      await sleep(100);
    }
    return { ev, logs, close };
  } catch (e) { close(); throw e; }      // never leave a headless browser running
}
const jpg = (d) => Buffer.from(d.slice(d.indexOf(',') + 1), 'base64');
const FRAME = (t, q, label) => `(() => { const d = OP.frame(${t}, ${q}); ${label ? `const cv = document.getElementById('cv'), c = cv.getContext('2d'); c.setTransform(1,0,0,1,0,0); c.fillStyle = '#000'; c.fillRect(0, 0, 250, 86); c.fillStyle = '#fff'; c.font = '700 60px sans-serif'; c.textAlign = 'left'; c.textBaseline = 'alphabetic'; c.fillText('${(+t).toFixed(2)}', 14, 64); return cv.toDataURL('image/jpeg', ${q});` : 'return d;'} })()`;

// progress on one line (a terminal) or every 10 % (a log file), with the time left
const TTY = process.stdout.isTTY, hms = (s) => s >= 60 ? `${Math.floor(s / 60)}m${String(Math.round(s % 60)).padStart(2, '0')}s` : `${Math.round(s)}s`;
function progress(label, n) {
  const t0 = Date.now(); let lastT = 0, lastP = -10;
  const tick = (i) => {
    const now = Date.now(), pct = Math.floor(100 * i / n);
    if (i < n && (TTY ? now - lastT < 400 : pct < lastP + 10)) return;
    lastT = now; lastP = pct;
    const el = (now - t0) / 1000, msg = `${label} ${i}/${n} frames · ${pct}% · ${hms(el)}${i && i < n ? ` · ~${hms(el / i * (n - i))} left` : ''}`;
    TTY ? process.stdout.write(`\x1b[2K\r${msg}`) : console.log(msg);
  };
  tick.done = () => { if (TTY) process.stdout.write('\x1b[2K\r'); return (Date.now() - t0) / 1000; };
  return tick;
}
function needFfmpeg() {
  if (spawnSync('ffmpeg', ['-version']).error) throw new Error('ffmpeg not found: install it (see README.md) or run scripts/setup.sh');
}

const srv = await serve(mode === 'preview' ? +(process.env.PORT || 8765) : 0), port = srv.address().port;
if (mode === 'preview') { console.log(`open http://127.0.0.1:${port}/   (add ?t=12.3 to hold one frame · Ctrl+C to stop)`); }
else {
  let P;
  try {
    if (mode === 'sheet' || mode === 'video') needFfmpeg();
    P = await openPage(port);
    const dur = await P.ev('OP.duration()');
    if (mode === 'check') {
      console.log(`duration ${dur.toFixed(2)} s · ${FPS} fps · browser ${CHROME}`);
      for (const s of await P.ev('OP.shots()')) console.log(`${s.id.padEnd(5)} ${s.at.toFixed(2).padStart(6)} → ${s.end.toFixed(2).padStart(6)}  (${(s.end - s.at).toFixed(2)} s)  ${s.note}`);
      console.log('captions:'); for (const c of await P.ev('OP.captions()')) console.log(`  ${c.s.toFixed(2).padStart(6)}–${c.e.toFixed(2).padEnd(6)} ${c.text}`);
      let bad = 0; for (let t = 0; t < dur; t += 0.25) { try { await P.ev(`OP.draw(${t})`); } catch (e) { bad++; console.log(`ERROR at ${t.toFixed(2)}: ${e.message.split('\n')[0]}`); } }
      if (P.logs.length) console.log(P.logs.join('\n'));
      const okay = !bad && !P.logs.length; console.log(okay ? 'CHECK OK' : 'CHECK FAILED'); if (!okay) process.exitCode = 1;
    } else if (mode === 'cues') {
      const cues = await P.ev('OP.cues()');
      fs.mkdirSync(path.join(ROOT, 'data'), { recursive: true });
      fs.writeFileSync(path.join(ROOT, 'data/cues.json'), JSON.stringify({ duration: dur, cues }, null, 1));
      console.log(`data/cues.json: ${cues.length} cues, ${dur.toFixed(2)} s`);
    } else if (mode === 'frames') {
      const dir = path.resolve(ROOT, rest[0] || 'review/frames'); fs.mkdirSync(dir, { recursive: true });
      for (const t of (rest[1] || '0').split(',').map(Number)) { fs.writeFileSync(path.join(dir, `t${t.toFixed(2)}.jpg`), jpg(await P.ev(FRAME(t, 0.92)))); }
      console.log(dir);
    } else if (mode === 'sheet') {
      const out = path.resolve(ROOT, rest[0] || 'review/all.jpg'), step = +(rest[1] || 0.5), cols = +(rest[2] || 9);
      let total = 0; for (let t = step / 2; t < dur; t += step) total++;
      const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'fs-sheet-')), tick = progress('sheet', total); let n = 0;
      for (let t = step / 2; t < dur; t += step) { fs.writeFileSync(path.join(tmp, `f${String(n++).padStart(4, '0')}.jpg`), jpg(await P.ev(FRAME(t, 0.8, true)))); tick(n); }
      tick.done();
      const rows = Math.ceil(n / cols); fs.mkdirSync(path.dirname(out), { recursive: true });
      const r = spawnSync('ffmpeg', ['-v', 'error', '-y', '-framerate', '1', '-i', path.join(tmp, 'f%04d.jpg'), '-vf', `scale=216:384,tile=${cols}x${rows}:padding=4:color=black`, '-frames:v', '1', '-q:v', '3', out]);
      fs.rmSync(tmp, { recursive: true, force: true });
      if (r.status) throw new Error('ffmpeg: ' + r.stderr); console.log(`${out} (${n} frames, every ${step} s)`);
    } else if (mode === 'video') {
      const out = path.resolve(ROOT, rest[0] || 'renders/video.mp4'); fs.mkdirSync(path.dirname(out), { recursive: true });
      const mix = path.join(ROOT, 'data/mix.wav'), hasMix = fs.existsSync(mix), a0 = rest[1] ? +rest[1] : 0, a1 = rest[2] ? Math.min(+rest[2], dur) : dur, n = Math.round((a1 - a0) * FPS);
      const ff = spawn('ffmpeg', ['-v', 'error', '-y', '-f', 'image2pipe', '-framerate', String(FPS), '-i', '-',
        ...(hasMix ? ['-ss', String(a0), '-t', String(a1 - a0), '-i', mix] : ['-f', 'lavfi', '-i', 'anullsrc=r=48000:cl=stereo']), '-map', '0:v', '-map', '1:a',
        '-c:v', 'libx264', '-preset', flags.has('--draft') ? 'ultrafast' : 'veryfast', '-crf', flags.has('--draft') ? '28' : '18', '-pix_fmt', 'yuv420p',
        '-c:a', 'aac', '-b:a', '192k', '-shortest', '-movflags', '+faststart', out], { stdio: ['pipe', 'inherit', 'inherit'] });
      let ffErr = null, ffCode = null; ff.on('error', (e) => { ffErr = e; }); ff.stdin.on('error', () => {});
      const closed = new Promise((r) => ff.on('close', (c) => { ffCode = c; r(c); }));
      const tick = progress(`video ${FPS} fps`, n);
      for (let i = 0; i < n && ffCode === null && !ffErr; i++) {
        const b = jpg(await P.ev(FRAME(a0 + i / FPS, flags.has('--draft') ? 0.8 : 0.93)));
        if (!ff.stdin.write(b)) await new Promise((r) => { ff.stdin.once('drain', r); closed.then(r); });
        tick(i + 1);
      }
      ff.stdin.end(); const code = await closed; const secs = tick.done();
      if (ffErr) throw new Error('ffmpeg could not start: ' + ffErr.message);
      if (code) throw new Error(`ffmpeg failed (exit ${code}); its message is above`);
      console.log(`${out} (${n} frames at ${FPS} fps, ${hasMix ? 'with data/mix.wav' : 'SILENT: no data/mix.wav'}, ${hms(secs)})`);
    }
  } catch (e) {
    console.error(`\n${mode} failed: ${e.message}`); process.exitCode = 1;
  } finally { P?.close(); srv.close(); }
}
