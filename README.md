# MiniCPM-o 5.5 Windows 一鍵安裝包（非官方，繁體中文）

點一個檔，把 MiniCPM-o 5.5 的即時視訊裝到自己的電腦：開鏡頭和麥克風，跟它講話。

### 📦 [下載安裝包](https://github.com/emilyduet/minicpm-o-5.5-windows/releases/latest)（點進去選 `minicpm-o-5.5-windows-oneclick.zip`）

⭐ **覺得有用，請按這一頁右上角的「Star」**，讓更多人找得到。教學影片：[Windows 一鍵安裝實測](https://youtu.be/ikY7MlxPSPM)

**這不是官方版本。** 模型、引擎、視訊網頁都是 [OpenBMB](https://github.com/OpenBMB) 的作品，我們只做了安裝程式和 Windows 的修改。
已經有人做了英文的一鍵包：[winidi/minicpm-o-5.5-windows-rtx5090](https://github.com/winidi/minicpm-o-5.5-windows-rtx5090)。這一包的差別是繁體中文、不能複製聲音、附解除安裝。

## 電腦要多大
- Windows 10 或 11（64 位元）
- NVIDIA 顯示卡，記憶體要放得下約 27 GB。**我們只在單張 RTX 5090（32 GB）測過；24 GB 的卡目前放不下，安裝程式會直接擋下來**
- 硬碟空約 30 GB（模型 24.66 GB）
- 不用裝 Visual Studio、CUDA Toolkit、Python、Node.js。只需要 NVIDIA 驅動程式和 Microsoft Visual C++ 執行階段（大部分電腦已經有；沒有的話安裝程式會告訴你去微軟哪裡下載）

## 怎麼裝
0. 下載 [minicpm-o-5.5-windows-oneclick.zip](https://github.com/emilyduet/minicpm-o-5.5-windows/releases/latest)（很小，只有安裝程式），解壓縮
1. 把這個資料夾放到你要的位置（路徑不要太長）。資料夾名字有中文、有空白都可以；但如果你用 `-ModelDir` 把模型放在別的地方，那個路徑要全英文（引擎開不了含中文的路徑，安裝程式會先擋）
2. 點 `安裝.bat`
3. 它會先檢查顯示卡和硬碟，不夠就停，不會裝到一半才失敗
4. 看清楚要下載什麼、多大，輸入 Y 同意
5. 等它跑完。模型最久；網路斷了再點一次 `安裝.bat`，會接著抓
6. 點桌面的「MiniCPM-o 5.5 即時視訊」或 `啟動.bat`，瀏覽器會打開，按「視訊」→「開始對話」，允許鏡頭和麥克風

Windows 可能會跳「Windows 已保護您的電腦」，因為這些檔案沒有數位簽章。這是真的沒有簽章，不是誤報；你信任來源再按「其他資訊」→「仍要執行」。我們不會叫你關防毒。

已經有模型檔？在這個資料夾開 PowerShell 跑 `.\安裝.bat -ModelDir D:\你的模型資料夾`。

## 怎麼關、怎麼移除
- 關掉：把啟動的那個黑色視窗關掉，顯示卡就會放掉
- 移除：點 `解除安裝.bat`。只刪這個資料夾裡裝進來的東西和桌面捷徑。想留模型就跑 `.\解除安裝.bat -KeepModels`

## 不能複製聲音
只用官方引擎內建的那一個預設聲音。介面沒有上傳聲音的地方；直接對引擎送自訂的參考聲音，會被拒絕（`custom_voice_disabled`）。

## 自己編譯、踩過的坑
引擎是官方 [tc-mb/llama.cpp-omni](https://github.com/tc-mb/llama.cpp-omni) 改到能在 Windows 編譯，再關掉自訂參考聲音。我們實際踩過的坑：
- 官方原版在 Windows 編不過（67 個錯誤，多半是只有 Mac／Linux 才有的寫法）
- 中文版 Windows 編譯時會有兩萬多行 C4819 警告，不是錯誤
- Node.js 22.12.0 在全中文的資料夾裡 npm 會當掉，所以安裝程式用 22.24.0
- 引擎開不了含中文的路徑，所以啟動程式改傳相對路徑
- 24 GB 的顯示卡放不下（實際用到約 27 GB），目前沒有解法
- 打字的「一問一答」會一直吐底線，請用即時視訊

## 下載的東西和授權
| 東西 | 從哪來 | 授權 |
|---|---|---|
| 模型 MiniCPM-o 5.5（Q4_K_M） | 安裝時從 huggingface.co/openbmb/MiniCPM-o-5_5-gguf 下載 | Apache-2.0 |
| 引擎 llama.cpp-omni（改過，Windows 版） | 引擎壓縮檔 | MIT，`engine/LICENSE`、`engine/licenses` |
| NVIDIA CUDA 執行檔（cudart、cublas、cublasLt） | 引擎壓縮檔，沒改 | NVIDIA CUDA EULA，`engine/licenses/LICENSE-NVIDIA-CUDA.txt`。This software contains source code provided by NVIDIA Corporation. |
| 官方視訊網頁 MiniCPM-o-Demo | 安裝時從 github.com/OpenBMB/MiniCPM-o-Demo 下載，**這一包裡沒有** | 官方沒有放授權檔，所有權利屬於 OpenBMB |
| Python 3.12、Node.js 22 和套件 | 安裝時從官方來源下載 | 各自的授權 |

## 已知問題
- **只在一台電腦測過**：Windows 11、單張 RTX 5090（32 GB）。其他顯示卡（包含 RTX 4090 和 50 系列其他型號）、Windows 10、沒裝過任何開發工具的全新電腦，都**沒測過**
- 24.66 GB 的模型下載，我們是用小檔案驗證「斷線會接著抓」，整包從頭抓到完沒有實際跑過一次（我們的網路太慢）
- 啟動時說連接埠被占用：上一次的還沒關，把黑色視窗關掉再開
- 編好的引擎是在 RTX 5090 那台電腦上編的（CUDA 12.8），別張卡可能開不起來
- 只會講中文和英文；講台語會變廣東話
- 它開口會晚 2～3 秒
- 全部只開在 127.0.0.1，聲音和畫面不會離開你的電腦

## 授權
安裝程式和這份說明是 EmilyDuet 做的，採 [CC BY-NC 4.0](LICENSE)：請標示 EmilyDuet，不可以商業使用。模型、引擎、官方網頁和其他下載的東西各自照上面表格的授權，細節在 [THIRD-PARTY.md](THIRD-PARTY.md)。

製作：[EmilyDuet](https://www.youtube.com/@EmilyDuet)
