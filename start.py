"""開 MiniCPM-o 5.5 即時視訊：引擎＋官方橋接＋官方網頁，全部只開在 127.0.0.1。關掉這個視窗就全部結束。
python start.py [--no-browser] [--check]     --check：載入成功就關掉（測試用）"""
import argparse, json, os, subprocess, sys, time, urllib.error, urllib.request, webbrowser
from pathlib import Path
R = Path(__file__).resolve().parent
a = argparse.ArgumentParser(); a.add_argument('--ctx', default='16384'); a.add_argument('--no-browser', action='store_true'); a.add_argument('--check', action='store_true'); a = a.parse_args()
cfg = json.loads((R / 'config.json').read_text(encoding='utf-8')) if (R / 'config.json').exists() else {}
M, D, E = Path(cfg.get('models') or R / 'models').absolute(), R / 'demo', R / 'engine'
exe, page, L, NODE = E / 'build/bin/llama-omni-server.exe', D / 'app/playground', R / 'log', R / 'runtime/node/node.exe'
NEED_MIB = 27500
for p in (exe, M / 'MiniCPM-o-5_5-Q4_K_M.gguf', *[M / x for x in ('audio', 'vision', 'tts', 'token2wav-gguf')], D / 'cpp/worker.py', page / 'dist/index.html', NODE):
    if not p.exists(): sys.exit(f'找不到 {p}\n→ 還沒裝好。請先點「安裝.bat」（裝到一半斷掉也是再點一次）。')
L.mkdir(exist_ok=True)
def ascii_path(p, what):  # 引擎開不了含中文的路徑（12/31 實測）；在安裝資料夾裡的就改傳相對路徑
    for c in (str(p), os.path.relpath(p, E) if os.path.splitdrive(p)[0].lower() == os.path.splitdrive(E)[0].lower() else ''):
        if c and c.isascii(): return c.replace('\\', '/')
    sys.exit(f'{what}的路徑裡有中文，引擎開不了：{p}\n→ 把它搬到全英文的路徑（例如 D:\\models），再跑一次「安裝.bat -ModelDir 新位置」。')
MODEL = ascii_path(M / 'MiniCPM-o-5_5-Q4_K_M.gguf', '模型')
NW = 0x08000000
def smi(q):
    try: return [int(x) for x in subprocess.run(['nvidia-smi', f'--query-gpu={q}', '--format=csv,noheader,nounits'], capture_output=True, text=True, timeout=15, creationflags=NW).stdout.splitlines()[0].split(',')]
    except Exception: return None
g = smi('memory.total,memory.used')
if g:
    free = g[0] - g[1]
    if free < NEED_MIB: sys.exit(f'顯示卡記憶體不夠：現在只剩 {free / 1024:.1f} GB，模型要用約 27 GB。\n→ 先關掉遊戲和其他 AI 程式再啟動。這次沒有載入任何東西。')
def call(url, data=None, to=5): return urllib.request.urlopen(urllib.request.Request(url, json.dumps(data).encode() if data else None, {'Content-Type': 'application/json'}), timeout=to).read()
def wait(url, p, name, sec=90, has=b''):
    for _ in range(sec * 2):
        if p.poll() is not None: raise SystemExit(f'{name}自己關掉了，原因看 log\\{p.log}')
        try:
            if has in call(url): return
        except OSError: pass
        time.sleep(.5)
    raise SystemExit(f'{name}沒開起來，原因看 log\\{p.log}')
P = []
def job():  # 這個視窗一關，底下開的程式全部跟著結束，顯示卡才會放掉
    import ctypes; from ctypes import wintypes as W
    k = ctypes.WinDLL('kernel32', use_last_error=True); k.CreateJobObjectW.restype = W.HANDLE; k.OpenProcess.restype = W.HANDLE
    class B(ctypes.Structure): _fields_ = [('a', ctypes.c_int64), ('b', ctypes.c_int64), ('LimitFlags', W.DWORD), ('c', ctypes.c_size_t), ('d', ctypes.c_size_t), ('e', W.DWORD), ('f', ctypes.c_size_t), ('g', W.DWORD), ('h', W.DWORD)]
    class X(ctypes.Structure): _fields_ = [('Basic', B), ('io', ctypes.c_uint64 * 6), ('m', ctypes.c_size_t * 4)]
    h = k.CreateJobObjectW(None, None); x = X(); x.Basic.LimitFlags = 0x2000  # KILL_ON_JOB_CLOSE
    k.SetInformationJobObject(W.HANDLE(h), 9, ctypes.byref(x), ctypes.sizeof(x))
    return lambda pid: k.AssignProcessToJobObject(W.HANDLE(h), W.HANDLE(k.OpenProcess(0x1F0FFF, False, pid)))
try: JOB = job()
except Exception: JOB = lambda pid: None
def run(cmd, cwd, log, **env):
    p = subprocess.Popen([str(x) for x in cmd], cwd=cwd, env=dict(os.environ, PYTHONUTF8='1', PYTHONNOUSERSITE='1', **env), stdout=open(L / log, 'wb'), stderr=subprocess.STDOUT, creationflags=NW); JOB(p.pid); p.log = log; P.append(p); return p
def busy(port):
    import socket; s = socket.socket(); s.settimeout(0.5)
    try: return s.connect_ex(('127.0.0.1', port)) == 0
    finally: s.close()
B = [str(p) for p in (19095, 8066, 8067, 22465, 9529) if busy(p)]
if B: sys.exit('這幾個連接埠已經有別的程式在用：' + '、'.join(B) + '\n多半是上一次開的還沒關（或是另一份 MiniCPM-o）。先把它關掉再開；找不到就重新開機。')
try:
    e = run([exe, '-m', MODEL, '-ngl', '99', '-c', a.ctx, '-b', '2048', '-ub', '512', '-t', '8', '--host', '127.0.0.1', '--port', '19095'], E, 'engine.log', OMNI_TTS_RETRY_FIRST='1', OMNI_O5_WINDOW_MODE='capacity', OMNI_O5_EAGER_PCM='1', OMNI_O5_AUDIO_GRACE_MS='120', OMNI_O5_REQUIRE_PROMPT_CACHE='1')
    print('載入模型，大約 1 分鐘…', flush=True); t0 = time.time(); wait('http://127.0.0.1:19095/health', e, '引擎', 180); out = R / 'output'; out.mkdir(exist_ok=True)
    # vision_backend 寫 metal 是官方的名字，意思是「一般的 GGUF 看圖」，在 Windows 會用 CUDA
    try: call('http://127.0.0.1:19095/v1/stream/omni_init', dict(media_type=2, duplex_mode=True, use_tts=True, fc_mode=False, vision_backend='metal', vision_coreml_model_path='', output_dir=ascii_path(out, '輸出資料夾')), 300)
    except urllib.error.HTTPError as x: raise SystemExit('模型載入失敗：' + x.read().decode()[:400] + '\n最常見的原因是顯示卡記憶體不夠。細節在 log\\engine.log')
    g = run([sys.executable, 'gateway.py', '--host', '127.0.0.1', '--port', '8066', '--internal-host', '127.0.0.1', '--internal-port', '8067'], D / 'cpp', 'gateway.log')
    w = run([sys.executable, 'worker.py', '--host', '127.0.0.1', '--port', '22465', '--backend-server-url', 'http://127.0.0.1:19095', '--gateway-url', 'http://127.0.0.1:8067'], D / 'cpp', 'worker.log')
    v = run([NODE, 'node_modules/vite/bin/vite.js', 'preview', '--host', '127.0.0.1', '--port', '9529'], page, 'page.log', PLAYGROUND_API_TARGET='http://127.0.0.1:8066')
    wait('http://127.0.0.1:22465/health', w, '橋接'); wait('http://127.0.0.1:8066/v1/models', g, '橋接', has=b'5.5'); wait('http://127.0.0.1:9529/', v, '網頁')
    u = smi('memory.used'); print(f'好了（{time.time() - t0:.0f} 秒' + (f'，顯示卡用了 {u[0] / 1024:.1f} GB' if u else '') + '）：http://127.0.0.1:9529/\n在網頁按「視訊」→「開始對話」，允許鏡頭和麥克風。要結束就關掉這個視窗。', flush=True)
    if not a.check:
        if not a.no_browser: webbrowser.open('http://127.0.0.1:9529/')
        while all(p.poll() is None for p in P): time.sleep(1)
        print('有一個程式自己關掉了，原因看 log 資料夾')
except KeyboardInterrupt: pass
finally:
    for p in P:
        if p.poll() is None: p.terminate()
