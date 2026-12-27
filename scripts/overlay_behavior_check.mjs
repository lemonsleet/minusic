#!/usr/bin/env node
import { spawn, execSync } from 'node:child_process';
import fs from 'node:fs';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';

const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const htmlPath = path.join(repoRoot, 'docs', 'design', 'prototype.html');
const candidates = [process.env.CHROME_PATH, 'C:/Program Files/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'].filter(Boolean);
const chrome = candidates.find(p => fs.existsSync(p));
if (!chrome) { console.error('Chrome/Edge not found'); process.exit(2); }
function freePort() { return new Promise((resolve, reject) => { const srv = net.createServer(); srv.listen(0, '127.0.0.1', () => { const p = srv.address().port; srv.close(() => resolve(p)); }); srv.on('error', reject); }); }
const sleep = ms => new Promise(r => setTimeout(r, ms));
const port = await freePort();
const userDataDir = path.resolve(os.tmpdir(), 'lmp-overlay-check-' + process.pid);
if (!path.isAbsolute(userDataDir) || userDataDir.includes('undefined')) throw new Error('Unsafe userDataDir');
const profileUrl = pathToFileURL(htmlPath).href;
let proc = null, ws = null;
try {
  proc = spawn(chrome, ['--headless=new', '--disable-gpu', '--noerrdialogs', '--disable-crash-reporter', '--disable-breakpad', '--no-first-run', '--remote-debugging-port=' + port, '--user-data-dir=' + userDataDir, 'about:blank'], { stdio: 'ignore' });
  let target = null;
  for (let i = 0; i < 50; i++) { try { const list = await (await fetch('http://127.0.0.1:' + port + '/json')).json(); target = list.find(t => t.type === 'page'); if (target) break; } catch {} await sleep(200); }
  if (!target) throw new Error('CDP not reachable');
  ws = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((res, rej) => { ws.onopen = res; ws.onerror = rej; });
  let msgId = 0; const pending = new Map();
  ws.onmessage = ev => { const m = JSON.parse(ev.data); if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); } };
  const send = (method, params = {}) => new Promise(resolve => { const id = ++msgId; pending.set(id, resolve); ws.send(JSON.stringify({ id, method, params })); });
  const evaluate = async expr => { const r = await send('Runtime.evaluate', { expression: expr, returnByValue: true, awaitPromise: true }); if (r.result?.exceptionDetails) throw new Error(JSON.stringify(r.result.exceptionDetails)); return r.result?.result?.value; };
  await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 1000, deviceScaleFactor: 1, mobile: false });
  await send('Page.navigate', { url: profileUrl });
  await sleep(1000);
  const assertions = [];
  const check = (name, ok, detail) => assertions.push({ name, ok: !!ok, detail });
  const dualExpr = "(() => { overlay = null; viewState = 'default'; go('library', undefined, {push:false}); const songTopBefore = document.querySelector('.song')?.getBoundingClientRect().top ?? 0; demoOverlay('both'); const top = document.querySelector('#topToastHost .toast-alert'); const msg = document.querySelector('#msgToastHost .msg-toast'); const tr = top?.getBoundingClientRect(), mr = msg?.getBoundingClientRect(); const songTopAfter = document.querySelector('.song')?.getBoundingClientRect().top ?? 0; const overlap = tr && mr ? !(tr.bottom <= mr.top || mr.bottom <= tr.top) : true; return { topExists: !!top, msgExists: !!msg, msgBottomStyle: msg?.style.bottom, overlap, deltaY: Math.abs(songTopAfter - songTopBefore), hosts: [!!document.getElementById('topToastHost'), !!document.getElementById('msgToastHost')] }; })()";
  const dual = await evaluate(dualExpr);
  check('topToastHost and msgToastHost both exist', dual.hosts[0] && dual.hosts[1], dual.hosts);
  check('dual channels coexist without overlap', dual.topExists && dual.msgExists && !dual.overlap, dual);
  check('message toast bottom gap is 124px on non-settings', dual.msgBottomStyle === '124px', dual.msgBottomStyle);
  check('overlay toast causes zero list layout shift', dual.deltaY === 0, dual.deltaY);
  const closeExpr = "(() => { document.querySelector('#topToastHost [data-t-close]')?.click(); return { topGone: !document.querySelector('#topToastHost .toast-alert'), bottomStillThere: !!document.querySelector('#msgToastHost .msg-toast') }; })()";
  const afterCloseTop = await evaluate(closeExpr);
  check('closing top alert does not dismiss bottom message toast', afterCloseTop.topGone && afterCloseTop.bottomStillThere, afterCloseTop);
  const setExpr = "(() => { msgNote = null; topAlert = null; renderToasts(); go('settings', undefined, {push:false}); pushMessageToast('设置页消息'); return document.querySelector('#msgToastHost .msg-toast')?.style.bottom; })()";
  const settingsBottom = await evaluate(setExpr);
  check('settings page message bottom gap is 32px', settingsBottom === '32px', settingsBottom);
  const dlgExpr = "(() => { msgNote = null; topAlert = null; renderToasts(); overlay = null; go('library', undefined, {push:false}); openDlg('dlg-confirm-delete'); const card = document.querySelector('.dlg-card'); const r = card?.getBoundingClientRect(); const cs = card ? getComputedStyle(card) : null; const btns = [...document.querySelectorAll('.dlg-card .dlg-btn')].map(b => { const br = b.getBoundingClientRect(); return { w: br.width, h: br.height }; }); return { w: r?.width, br: cs?.borderRadius, btns }; })()";
  const dlg = await evaluate(dlgExpr);
  check('D1 dialog width <= 320 and radius 24px', dlg.w <= 320.5 && dlg.br === '24px', { w: dlg.w, br: dlg.br });
  check('D1 dialog buttons equal width and height 48px', dlg.btns.length === 2 && Math.abs(dlg.btns[0].w - dlg.btns[1].w) < 1 && dlg.btns.every(b => Math.abs(b.h - 48) < 1), dlg.btns);
  const failed = assertions.filter(a => !a.ok);
  console.log(JSON.stringify({ tool: 'overlay_behavior_check', passed: assertions.length - failed.length, failed: failed.length, assertions }, null, 2));
  process.exitCode = failed.length ? 1 : 0;
} catch (err) { console.error('overlay_behavior_check error:', err?.message || err); process.exitCode = 1; }
finally {
  if (ws) { try { ws.close(); } catch (e) {} }
  if (proc && proc.pid) {
    try { execSync('taskkill /PID ' + proc.pid + ' /T /F', { stdio: 'ignore' }); } catch (e) {}
  }
  await sleep(500);
  try { fs.rmSync(userDataDir, { recursive: true, force: true }); } catch (e) {}
}