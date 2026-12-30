"""從官方 Hugging Face 下載 MiniCPM-o 5.5 的模型檔。中斷後重跑會接著抓，抓完核對 SHA-256。
python download.py <目的資料夾> <models.json>    （測試用：環境變數 MC55_BASE 可換來源）"""
import hashlib, json, os, sys, time, urllib.request

def sha(path, label):
    h, done, size = hashlib.sha256(), 0, max(1, os.path.getsize(path))
    with open(path, 'rb') as f:
        while b := f.read(16 << 20):
            h.update(b); done += len(b); print(f'\r  核對 {label} {done * 100 // size:3d} %   ', end='', flush=True)
    print('\r' + ' ' * 80 + '\r', end=''); return h.hexdigest()

def fetch(url, part, size, label):
    for attempt in range(30):
        have = os.path.getsize(part) if os.path.exists(part) else 0
        if have > size: os.remove(part); have = 0
        if have == size: return
        try:
            req = urllib.request.Request(url, headers={'Range': f'bytes={have}-', 'User-Agent': 'minicpm-o-windows-installer'})
            with urllib.request.urlopen(req, timeout=60) as r, open(part, 'ab') as f:
                if r.status != 206 and have: raise OSError(f'伺服器不支援續傳（{r.status}）')
                t = time.time(); got = 0; last = 0
                while b := r.read(1 << 20):
                    f.write(b); got += len(b); have += len(b)
                    if time.time() - last > 1:
                        last = time.time(); sp = got / max(.1, last - t)
                        print(f'\r  {label}：{have / 1e9:6.2f} / {size / 1e9:.2f} GB　{sp / 1e6:5.1f} MB/秒　約剩 {(size - have) / max(1, sp) / 60:.0f} 分   ', end='', flush=True)
            print()
        except (OSError, urllib.error.URLError) as e:
            print(f'\n  連線中斷（{e}），{min(60, 3 * attempt + 3)} 秒後接著抓…', flush=True); time.sleep(min(60, 3 * attempt + 3))
    sys.exit('  一直連不上。再點一次「安裝.bat」會從停下來的地方接著抓。')

def main():
    target, manifest = sys.argv[1:3]; m = json.load(open(manifest, encoding='utf-8'))
    base = os.environ.get('MC55_BASE') or f'https://huggingface.co/{m["repo"]}/resolve/{m["revision"]}'
    for f in m['files']:
        path = os.path.join(target, *f['path'].split('/')); os.makedirs(os.path.dirname(path), exist_ok=True); ok = path + '.ok'
        if os.path.exists(path) and os.path.getsize(path) == f['size']:
            if os.path.exists(ok) or sha(path, f['path']) == f['sha256']:
                open(ok, 'w').close(); print('  已有     ' + f['path'], flush=True); continue
            sys.exit(f'  {path} 大小對但內容不對。請把它刪掉，再點一次「安裝.bat」。')
        if os.path.exists(path): sys.exit(f'  {path} 已經存在但大小不對。請把它搬走或刪掉，再點一次「安裝.bat」。')
        fetch(f'{base}/{f["path"]}', path + '.part', f['size'], f['path'])
        if sha(path + '.part', f['path']) != f['sha256']:
            os.remove(path + '.part'); sys.exit(f'  {f["path"]} 抓回來的內容不對（檢查碼不符），已刪掉。再點一次「安裝.bat」。')
        os.replace(path + '.part', path); open(ok, 'w').close(); print('  完成     ' + f['path'], flush=True)

main()
