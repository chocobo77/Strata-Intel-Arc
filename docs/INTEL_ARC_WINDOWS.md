# Intel Arc on Windows —— Strata-Intel-Arc fork 部署指南

> *English abstract: upstream Strata now ships Intel SYCL engines for Windows, but only prebuilt (AOT) for `bmg-g31` — Arc Pro B70 /
> B65 — with no SPIR-V fallback. This fork adds the native Windows build path for `bmg-g21` (Arc B580 / B570 / B50 / B60), plus Arc
> GPU-monitoring, model-load-flow and tray fixes. The guide below is Chinese-primary; all commands are universal.*

本页面面向使用 **Intel Arc 独显**（A 系列 Alchemist 或 B 系列 Battlemage）+ **Windows 11** 的用户。上游从 0.1.78 起在 Windows 上支持
Intel Arc 的 `strata` SYCL 引擎（`engine/sycl`），但官方包只为 **`bmg-g31`（Arc Pro B70 / B65）** 预编译、**没有 SPIR-V 回退**：
`bmg-g21`（B580 / B570 / B50 / B60）与 A 系列卡仍然必须自己编译。本 fork 补上这条路：`bmg-g21` 的原生 Windows 引擎包，加上文末列出的
Arc 修复。平台背景先看 [Intel Arc on Linux and Windows](INTEL_ARC.md)；本页是 Windows fork 的部署指南。

> **Measured on:** Intel Arc B580 12 GB（Battlemage，`bmg-g21`）、Windows 11、32 GB 内存、oneAPI DPC++ 2026.0.0 Build 20260331、
> 引擎 0.1.75.0（`q4_lite` 几何、AOT `bmg-g21`）、Qwen4-35B-A3B UD-IQ4_XS 128K 上下文。本 fork 在此机端到端运行（聊天、视觉、GPU
> 遥测）；本页不宣称任何跑分数字。

## 快速开始

最短可用路径，按序执行。第 1-3 步构建引擎包；第 4-6 步把它装进正常的 Strata 安装。

> **网络慢或被墙？** 第 1 步的 `git clone` 与第 2 步的工具链 / Intel 下载就是在墙内最容易超时的两处。镜像与代理配方（全部实测）见
> [翻墙网络下的镜像与代理](#翻墙网络下的镜像与代理)。

1. 装好工具链（见下节），然后克隆 fork：

   ```bat
   git clone https://github.com/chocobo77/Strata-Intel-Arc.git
   cd Strata-Intel-Arc
   ```

2. 为**你的**卡构建引擎包（AOT 目标表见下；B580/B570/Pro B60 用 `bmg-g21`）：

   ```bat
   set SHAPE=q4_lite
   python tools\packaging\build_sycl_windows.py ^
     --oneapi "C:\Program Files (x86)\Intel\oneAPI" ^
     --vcvars "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" ^
     --aot bmg-g21 --out out-q4-sycl-win --smoke --jobs 8
   ```

   脚本会编译 `engine/sycl`、校验 `strata.exe --geometry` 输出 `q4_lite`、打包 oneAPI 与 VC 运行时 DLL、校验包并做冒烟测试，
   结束标志是 `built: out-q4-sycl-win`。

   0.1.78 起打包默认要求 **PDB 符号**（`STRATA_KEEP_SYMBOLS=1`）：脚本会把 `strata.pdb` 收到 `symbols\<包名>\`（不进包内），
   `--exe` 指向一个旁边没有 PDB 的 exe 时会停。只想做测试构建就 `set STRATA_KEEP_SYMBOLS=0`。

3. 若尚无官方 Strata 桌面版（当前 0.2.29），从上游 releases 安装（[INSTALL.md](INSTALL.md)）。本 fork 复用官方应用、host 与 Control
   运行时；只有引擎和少数文件来自本 fork。

4. 把引擎包拷进应用的组件目录（Strata 关闭状态下）：

   ```bat
   xcopy /E /I /Y out-q4-sycl-win\<版本>-windows-x86_64-sycl ^
     "%LOCALAPPDATA%\Strata\components\shapes\q4_lite\engine\<版本>-windows-x86_64-sycl"
   ```

   `<版本>` 是引擎的构建号，构建脚本会在 `built:` 行打印（本 fork 验证过的是 `0.1.75.0`；从 0.1.78 源码构建就是 `0.1.78`）。

5. 把 fork 改过的 5 个运行时文件覆盖到安装目录的对应位置（目录布局相同，`host\server` 与 `control\serve`）：
   `app\host\server\` 下的 `windows-gpu.mjs`、`device-probes.mjs`、`index.mjs`、`native-control.mjs`，以及 `terminal\serve\` 下的
   `server.py`。可选：用 fork 构建的壳替换 `strata-desktop.exe` 以获得托盘图标（见进阶节）。

6. 启动 Strata，用 **模型 → 使用我已有的模型文件** 添加模型（指向含模型 `.gguf` 的文件夹），然后**加载模型**。fork 的加载流修复
   使这种本地安装的模型直接加载，而不再每次重跑安装器（上游会弹一个什么都不下载、却每次加载都出现的"下载"对话框）。

## 需要准备什么

| 组件 | 本文验证版本 | 说明 |
| --- | --- | --- |
| Windows | 11 | WebView2 运行时随官方安装器提供 |
| Intel Arc 驱动 | 当前版（Level Zero 加载器与计算运行时随驱动提供） | `sycl-ls` 必须列出 Arc；新驱动装完建议重启 |
| Visual Studio 2022 Build Tools | 17.x 含 Windows 10/11 SDK | 提供 `link.exe`；链接必须有 SDK |
| Intel oneAPI DPC++ 编译器 | 2026.0.0（本 fork 引擎的验证版本） | `compiler\latest\bin` 下的 `icx.exe`；整个 "oneAPI Toolkit" 包均可 |
| cmake + ninja | cmake 4.x、ninja 1.13 | `python -m pip install cmake ninja` 最快；winget 亦可 |
| Python 3 | 3.12+ | 打包脚本与 Control 运行时 |
| Rust (stable) + Node.js | 可选，仅源码构建桌面壳时需要 | 见进阶节 |

**墙内网络：** Intel CDN 可能极慢、GitHub 可能 TLS 失败。完整实测配方——rsproxy 的 rustup、TUNA 的 crates 索引、git/gh 走本地代理、
Intel 安装器下载与哈希校验——见[翻墙网络下的镜像与代理](#翻墙网络下的镜像与代理)。网络通畅者无需任何配置。

## 每张卡的 AOT 目标

| 卡 | `--aot` | 说明 |
| --- | --- | --- |
| Arc B580 / B570 / Pro B60 | `bmg-g21` | B580 上实测 |
| Arc Pro B70 | `bmg-g31` | 上游维护者用此卡 |
| Arc A 系列（A750、A770 等） | （省略 `--aot`） | 包在首次启动时从 SPIR-V JIT 编译（约一分钟）；Alchemist 无 AOT 目标 |

构建时间随并发数增长：32 GB 内存下 8 并发较舒适（AOT 设备代码吃内存）；脚本默认 8。

## 验证安装

| 检查 | 命令 / 位置 | 预期 |
| --- | --- | --- |
| 引擎几何 | `out-q4-sycl-win\0.1.75.0-windows-x86_64-sycl\strata.exe --geometry` | `q4_lite` |
| 包完整性 | `python tools\packaging\package_engine.py --verify <package folder>` | `ok` 与 manifest 哈希 |
| 引擎服务 | 模型加载后访问 `http://127.0.0.1:18500/health` | HTTP 200 |
| GPU 遥测 | Strata 模型页的 GPU 面板 | 负载、显存、温度可读（不再"—"）；功率与 PCIe 在 Arc 上按设计不可用 |
| 托盘图标 | Strata 运行时的系统托盘 | Strata 图标与 打开/退出 菜单（仅 fork 构建的壳） |

## 参考模型配置

本 fork 验证所用的配置，Qwen4-35B-A3B UD-IQ4_XS + 12 GB 卡（取自应用自身运行配置，仅键值）：

```json
{
  "exe": "component:strata-q4-lite",
  "args": ["--native", "<models>\\trunk40-UD-IQ4_XS.gguf", "--native-dense-gguf", "<models>\\trunk40-UD-IQ4_XS.gguf",
           "--ple-gguf", "<models>\\engram-Q8_0.gguf", "--expert-profile", "<models>\\expert-profile-40x256.bin",
           "--expert-cache", "auto", "--mmap-experts", "--prefill", "auto:16384", "--kv", "int8", "--spec", "2",
           "--max-context", "131072", "--kv-resident", "20480", "--vram-reserve-mib", "512",
           "--vision", "<models>\\mmproj-BF16.gguf"],
  "backend": "sycl"
}
```

VRAM 留约 1.5 GB 余量（见 [INTEL_ARC.md](INTEL_ARC.md)）；12 GB 卡上 `--kv-resident` 不要超过 [CAPABILITIES.md](CAPABILITIES.md)
表对你上下文长度的允许值。模型文件：Hugging Face 上的 Strata 包（`strata-engine/Qwen4-35B-A3B-Strata`）或 Unsloth GGUF 文件夹；
应用扫描按内容识别上述目录布局。

## 进阶：从源码构建桌面壳

仅当你想要整个应用都来自源码（含不碰安装目录的托盘图标）时需要：

1. tauri-build 会检查的占位（均被 git 忽略）：`app\host\dist\index.html`（任意内容）与
   `app\desktop\src-tauri\resources\harness\placeholder.txt`（任意内容）。
2. `cd app\desktop\src-tauri && cargo build --release`（需 Rust 工具链；慢网络下配 cargo 源镜像）。产物为
   `target\release\strata-desktop.exe`。
3. 壳在运行时从安装目录读 host 与 Control，所以替换已安装壳（Strata 关闭时）：把现有 `strata-desktop.exe` 改名留底，拷入新壳。
   官方安装器的 `host\`、`control\` 与引擎组件保持第 4-5 步安装的原样。

`app\desktop` 下 `npm run build` 可产出完整 NSIS 包；另需 `npm install` 与其 harness staging 步骤（要联网）。

## 本 fork 相对上游的改动

| 领域 | 改动 | 文件 |
| --- | --- | --- |
| 引擎 | `strata` SYCL 引擎的原生 Windows 构建路径（`q4_lite` 及其他几何，AOT `bmg-g21`） | `tools/packaging/build_sycl_windows.py` 用法、`engine/sycl` |
| 引擎参数 | Windows 的 Intel 运行配置写 `--mmap-experts`：驻留专家 arena 在 Windows 上是可换页内存，GPU 读它在第 0 层后卡死（#267 "timed out at layer N"），改 mmap 读 GGUF | `terminal/strata_cli/launch/adopt.py` |
| GPU 监控 | 重复 DirectX LUID 条目回退，Arc 遥测不再显示"—" | `app/host/server/windows-gpu.mjs`、`device-probes.mjs` |
| 模型加载 | 本地文件安装的模型不再每次加载重跑安装器（与空"下载"对话框） | `app/host/server/native-control.mjs` |
| 静态文件 | host 文件服务的路径边界检查 | `app/host/server/index.mjs` |
| 托盘 | 客户端运行期间系统托盘图标 | `app/desktop/src-tauri/src/shell.rs`、`main.rs` |
| Arc 模型路由 | 把 Windows Qwen4 的架构闸门从 `bmg-g31` 放宽到 `bmg-g31` + `bmg-g21`（上游只放行 B70/B65）；`bmg-g21` 上不下载模型，用本机文件 | `terminal/strata_control/intel_app.py` |

上游 0.1.78 已把 Qwen4 接入 Intel 路由（`setup.py` 的 `intel_control_setup()` 与 `strata_mcp.py` 都改走 `intel_app.route_here`），
所以本 fork 早期为绕过闸门打的 5 处客户端补丁现已收敛为上表最后一行的两处判断。

对 `engine/src/q4lite/**`（CUDA/HIP 的 q4lite 引擎）做过一轮代码审查修复，但这些源码**不参与** `engine/sycl` 的构建，
本版分支未把它们带过来；留在 `archive-0.2.28` 分支上备查。

上游 Strata 与其 MIT 许可适用于此处全部内容；本 fork 不附加新许可条款。

## 翻墙网络下的镜像与代理

可选阅读：网络通畅（GitHub、Intel、Rust/PyPI 端点均可达）者可跳过。以下全部是本 fork 准备时的连接（2026-12，中国大陆）实测所需；
任何超时主机的解法同理。

### 先诊断

```bat
curl -sI --max-time 12 https://github.com
curl -sI --max-time 12 https://api.github.com
curl -sI --max-time 12 https://registrationcenter-download.intel.com
```

`github.com` 超时（000）而 `api.github.com` 仍 200，说明干扰按主机区分而非断网——下面的代理配方正好修失败的那个主机。
运行 Clash/mihomo 时查本地代理端口（默认混合端口 7890）：

```powershell
Get-NetTCPConnection -State Listen -LocalPort 7890,7897,10808,10809 -ErrorAction SilentlyContinue
Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' | Select-Object ProxyEnable, ProxyServer
```

### Rust 工具链（rsproxy）

实测中 `static.rust-lang.org` 仅 ~15 KB/s。bootstrap 与工具链走 rsproxy：

```bat
curl -sSL -o %TEMP%\rustup-init.exe https://rsproxy.cn/rustup/dist/x86_64-pc-windows-msvc/rustup-init.exe
set RUSTUP_DIST_SERVER=https://rsproxy.cn
set RUSTUP_UPDATE_ROOT=https://rsproxy.cn/rustup
%TEMP%\rustup-init.exe -y --default-toolchain stable --profile minimal
```

### Cargo crates（TUNA sparse）

实测中 rsproxy 的 *sparse* 索引解析不出任何包（`no matching package named serde`）；其 git 索引与 TUNA 的 sparse 索引可用。
写入 `%USERPROFILE%\.cargo\config.toml`：

```toml
[source.crates-io]
replace-with = 'tuna-sparse'

[source.tuna-sparse]
registry = "sparse+https://mirrors.tuna.tsinghua.edu.cn/crates.io-index/"

[net]
git-fetch-with-cli = true
```

### GitHub（clone、push、gh 登录）

git 代理持久配置（仓库级）、GitHub CLI 按会话环境变量：

```bat
git config http.https://github.com.proxy http://127.0.0.1:7890
set HTTPS_PROXY=http://127.0.0.1:7890
gh auth login --hostname github.com --git-protocol https --web
```

`gh auth login --web` 会打印一次性代码并等待；在能访问 GitHub 的浏览器打开 https://github.com/login/device 完成授权。
`winget` 从 GitHub releases 下载，实测在 "Downloading" 处零字节挂死——挂死的 `winget install` 直接杀掉，改用
`winget show <id>` 打印的 URL 用 `curl` 取包（见下节）。

### Intel CDN（oneAPI 编译器下载）

实测症状：winget 在 "Downloading" 挂死；单流 `curl` 0.03-0.9 MB/s 爬行后停滞；同一主机加并发连接起初无数据。
完成 1.8 GB 离线安装器的做法：

1. 从 manifest 读 URL 与官方哈希：`winget show Intel.OneAPI.Toolkit`（"Installer Url" 与 "Installer SHA256" 行）。
2. 用 `curl` 下载：单流停滞或连接中途重置时用分段并发请求（每段一个 `curl -r <start>-<end>`，完成的段追加、失败段断点重试）；
   单流仅停止增长时用 `curl -C -` 续传。
   并发数别贪多：实测 12 并发同时请求全部 0 字节，降到 3 并发错峰启动即恢复 ~12 MB/s。
3. **安装前必须校验 SHA256。** 实测出现过续传文件字节数正确但哈希错误——完整大小的文件里有损坏区。
   `Get-FileHash <file> -Algorithm SHA256` 必须等于 manifest 值。
4. 用校验过的文件静默安装（旗标取自 winget 安装说明）：

   ```bat
   oneapi-toolkit-offline.exe -a --silent --eula accept -p=NEED_VS2019_INTEGRATION=0 -p=NEED_VS2022_INTEGRATION=0 -p=NEED_VS2026_INTEGRATION=0
   ```

PyPI（`python -m pip install cmake ninja`）实测无需镜像；pip 源超时才需另配：

```bat
python -m pip install cmake ninja -i https://pypi.tuna.tsinghua.edu.cn/simple
```

## 历史 / 较早的测量

> **Measured on:** Arc B580 12 GB、Windows 11、引擎 0.1.75.0 `q4_lite` AOT `bmg-g21`、icx 2026.0.0 Build 20260331、
> Qwen4-35B-A3B UD-IQ4_XS、128K 上下文、2026-12-07。仓库迁移后的全源码构建：134/134 对象、几何校验、包校验与最小 PATH 冒烟
> 测试全过。LUID 修复后 GPU 面板可读负载/显存/温度；模型在本 fork 准备会话中加载并服务了聊天与视觉请求。