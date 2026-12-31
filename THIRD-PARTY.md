# 第三方的東西和授權

這個專案本身只有安裝程式。下面這些都不是我們的作品，各自照自己的授權。

| 東西 | 作者 | 怎麼來的 | 授權 |
|---|---|---|---|
| MiniCPM-o 5.5 模型（GGUF，Q4_K_M） | OpenBMB | 安裝時從 https://huggingface.co/openbmb/MiniCPM-o-5_5-gguf 下載（固定版本 `409762fc4236f3ed9b1e32bbcd68522a6ca4817f`），**這個專案裡沒有** | Apache-2.0（`licenses/LICENSE-MiniCPM-o-5.5-model-Apache-2.0.txt`） |
| 引擎 llama.cpp-omni | The ggml authors、tc-mb | 我們把 https://github.com/tc-mb/llama.cpp-omni （版本 `0f7114f0`）改到能在 Windows 編譯、關掉自訂參考聲音，編好放在 Releases 的 `engine-win-cuda12-rtx5090.zip` | MIT（`licenses/LICENSE-llama.cpp-omni-MIT.txt`，壓縮檔裡也有） |
| 引擎用到的 curl、cpp-httplib、nlohmann/json、linenoise | 各自的作者 | 編在引擎裡 | 見 `licenses/` |
| 預設聲音 `default_ref_audio.wav` | 隨官方引擎專案發布 | 在引擎壓縮檔裡，跟官方專案的檔案一模一樣，沒改 | 隨引擎專案（MIT）。是誰的聲音，官方沒有說明 |
| NVIDIA CUDA 執行檔（cudart64_12.dll、cublas64_12.dll、cublasLt64_12.dll） | NVIDIA | 在引擎壓縮檔裡，沒改 | NVIDIA CUDA EULA（`licenses/LICENSE-NVIDIA-CUDA.txt`）。This software contains source code provided by NVIDIA Corporation. |
| 官方視訊網頁 MiniCPM-o-Demo | OpenBMB | 安裝時從 https://github.com/OpenBMB/MiniCPM-o-Demo 下載（固定版本 `d7936645`），**這個專案和壓縮檔裡都沒有，也沒有放改過的檔** | 官方沒有放授權檔，所有權利屬於 OpenBMB。只下載到使用者自己的電腦給他自己用 |
| Python 3.12.10 | Python Software Foundation | 安裝時從 nuget.org 下載 | PSF License |
| Node.js 22.24.0 | OpenJS Foundation | 安裝時從 nodejs.org 下載 | MIT |
| fastapi、uvicorn、httpx、websockets，和官方網頁用到的 npm 套件 | 各自的作者 | 安裝時用 pip、npm 下載 | 各自的授權 |

已經有人做了英文的一鍵安裝包：https://github.com/winidi/minicpm-o-5.5-windows-rtx5090 （不是我們做的，我們沒有用它的程式）。
