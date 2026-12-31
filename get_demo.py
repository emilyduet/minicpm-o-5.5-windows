"""下載官方視訊網頁（OpenBMB/MiniCPM-o-Demo 固定版本）到 demo 資料夾。
git clone 太慢或斷線（fatal: early EOF）時用這個：一個檔一個檔抓，失敗自動重試，可以重跑接著抓，抓完逐檔核對。
python get_demo.py [目的資料夾]"""
import hashlib,json,sys,time,urllib.parse,urllib.request; from concurrent.futures import ThreadPoolExecutor; from pathlib import Path
REPO,REV='OpenBMB/MiniCPM-o-Demo','d793664583d5d84aa72bc9d38a6a27bf8a0e81c3'; O=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path(__file__).resolve().parent/'demo'
def get(url,n=8):
    for k in range(n):
        try: return urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'get-demo'}),timeout=120).read()
        except Exception as e: err=e; time.sleep(2+3*k)
    raise SystemExit(f'抓不到 {url}\n{err}\n等一下再跑一次，抓過的不會重抓')
sha=lambda b: hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
T=[x for x in json.loads(get(f'https://api.github.com/repos/{REPO}/git/trees/{REV}?recursive=1'))['tree'] if x['type']=='blob']
def one(x):
    f=O/x['path']
    if f.exists() and sha(f.read_bytes())==x['sha']: return 0
    b=get(f'https://raw.githubusercontent.com/{REPO}/{REV}/'+urllib.parse.quote(x['path']))
    if sha(b)!=x['sha']: raise SystemExit('內容不對：'+x['path'])
    f.parent.mkdir(parents=True,exist_ok=True); f.write_bytes(b); return len(b)
t=time.time(); done=0; print(f'共 {len(T)} 個檔、{sum(x["size"] for x in T)/1e6:.0f} MB',flush=True)
with ThreadPoolExecutor(16) as ex:
    for i,n in enumerate(ex.map(one,T),1):
        done+=n
        if i%40==0 or i==len(T): print(f'{i}/{len(T)}　{done/1e6:.0f} MB　{time.time()-t:.0f} 秒',flush=True)
print('好了：demo 資料夾（每個檔都核對過）')
