# ChatGPT 桌面壳（chatgpt-shell）

极简、极小体积（安装包 1 MiB 级）的 ChatGPT 桌面端。基于 [Tauri 2](https://tauri.app/) + Rust，不内置浏览器内核，直接调用系统 WebView2，安装后按 **Alt+X** 随时唤出 / 收起小窗，关窗自动收进系统托盘。

派生自本机的 [doubao-shell](https://github.com/UncleJokerly/doubao-shell-main)（它又派生自 [deepseek-shell](https://github.com/benhack20/deepseek-shell)），本项目做了四处改动：加载 ChatGPT 而非豆包、快捷键由 `Alt+D` 改为 `Alt+X`、bundle 标识换成 `com.chatgpt.shell`（三个壳可共存）、窗口略放大以适配 ChatGPT 的响应式布局。

> **先确认这一条**：本壳不配置任何代理，ChatGPT 能不能打开完全取决于**这台机器的网络栈**。详见下文「网络前提」。

## 下载

Windows x64 安装包 `v0.1.1` 支持在窄窗显示 ChatGPT 原生「思考」按钮。[GitHub Releases](https://github.com/UncleJokerly/chatgpt-shell-main/releases/tag/v0.1.1) · [Gitee 下载](https://gitee.com/UncleJokerly/chatgpt-shell-main/raw/binaries/chatgpt-shell_0.1.1_x64-setup.exe)

### v0.1.0 历史下载

| 文件 | 大小 | MD5 | 说明 |
| --- | --- | --- | --- |
| [`chatgpt-shell_0.1.0_x64-setup.exe`](https://github.com/UncleJokerly/chatgpt-shell-main/releases/download/v0.1.0/chatgpt-shell_0.1.0_x64-setup.exe) | 1.16 MiB | `4f7e172a45a2ad7db61d6e92b058bf9f` | NSIS 安装包，装到 `%LOCALAPPDATA%\chatgpt-shell`，免管理员权限 |
| [`chatgpt-shell_0.1.0_windows_x64_portable.zip`](https://github.com/UncleJokerly/chatgpt-shell-main/releases/download/v0.1.0/chatgpt-shell_0.1.0_windows_x64_portable.zip) | 1.39 MiB | `958a7db484660e2753997e0d2fa11522` | 免安装绿色版，解压双击即用（换键只能改代码重编，没有安装目录概念，也不写自启） |

两者都要求目标机器装有 WebView2 Runtime（Win10/11 随 Edge 自带），且本机网络能到达 `chatgpt.com`（见「网络前提」）。未做代码签名，首次运行 SmartScreen 会弹警告，点「仍要运行」即可。

访问 GitHub 不便时，走 Gitee 的 `binaries` 孤儿分支直链（与 Release 附件是同一份文件，MD5 同上）：

- 安装包：<https://gitee.com/UncleJokerly/chatgpt-shell-main/raw/binaries/chatgpt-shell_0.1.0_x64-setup.exe>
- 绿色版 zip：<https://gitee.com/UncleJokerly/chatgpt-shell-main/raw/binaries/chatgpt-shell_0.1.0_windows_x64_portable.zip>

## 与 doubao-shell / deepseek-shell 的差异

| 项目 | deepseek-shell | doubao-shell | chatgpt-shell |
| --- | --- | --- | --- |
| 加载地址 | `https://chat.deepseek.com/` | `https://www.doubao.com/` | `https://chatgpt.com/` |
| 唤出快捷键 | `Alt+Space` | `Alt+D` | `Alt+X` |
| bundle 标识 | `com.lenovo.deepseek-shell` | `com.doubao.shell` | `com.chatgpt.shell` |
| 窗口 | 400×700 | 420×720，最小 340×480 | 460×760，最小 380×500 |
| 网络 | 国内直连可达 | 国内直连可达 | 取决于本机代理/TUN，壳本身不配置 |
| 开机自启 | `installer.nsh` 写 `autostart.flag` 但无人读取（死代码） | 安装写标志 → Rust 首启消费并调用 autostart 插件 → 删标志 | 同 doubao-shell，直接复用 |

三个壳的 `identifier` 各不相同，安装目录、开始菜单项、注册表自启值名（= `productName`）都互不覆盖，可以同时装。

## 网络前提

ChatGPT 与豆包最大的区别就在这里：**壳本身不解决翻墙，它只是 WebView2 的容器，走的是这台机器的网络栈**（系统代理 / PAC / TUN 接管都算，壳一个都不配置）。

本机实测（2026-11-05，v2rayN + xray）：

- 起手时 `HKCU\...\Internet Settings` 是 `ProxyEnable = 0`、`ProxyServer = 127.0.0.1:7897`，`curl https://chatgpt.com/` 直连 12 秒超时 —— 这种状态下小窗只会显示 Edge 的“无法访问此页面”。
- 中途本机网络栈变了：`ProxyServer` 改指 `127.0.0.1:10808`，还多了 PAC `http://127.0.0.1:10811/pac`，而 `ProxyEnable` **仍是 0**。此时裸 `node` 直连 `https://chatgpt.com/` 返回 **200**，小窗**没动任何开关**就把 ChatGPT 首页渲染出来了 —— 说明流量已被全局接管（TUN 一类），系统代理开关对 WebView2 不再是决定因素。
- 反面证据：给这个壳硬写 `--proxy-server=http://127.0.0.1:7897`（端口还在监听但已经不通）时，小窗整页白屏。所以本项目**默认不写死代理**。

日常用法：能翻出去就正常显示；打不开先在窗口里按 `F5` / `Ctrl+R` 重载（改完代理开关不用重启进程），仍不行再确认系统代理 / PAC / TUN 是否覆盖到 `chatgpt.com`。

如果确实想让这个壳无视系统设置、永远走某个端口，可以在 `src-tauri/tauri.conf.json` 的窗口配置里加 `additionalBrowserArgs`（Windows 专用字段；wry 默认的 `--disable-features=msWebOOUI,msPdfOOUI,msSmartScreenProtection` 需要自己带上）：

```json
"additionalBrowserArgs": "--proxy-server=http://127.0.0.1:7897 --disable-features=msWebOOUI,msPdfOOUI,msSmartScreenProtection"
```

代价就是上面那条反面证据：代理软件换端口或关掉，小窗立刻白屏。

另外：ChatGPT 需要登录且对机房/异常 IP 会风控，首次使用请在小窗里完成登录；登录态由 WebView2 的用户数据目录持久化（`%LOCALAPPDATA%\com.chatgpt.shell`），不需要每次重登。

## 功能

- **Alt+X 全局快捷键**：任何应用里按下即可唤出/收起 ChatGPT 小窗。
- **托盘常驻**：关闭窗口只是隐藏，进程继续留在托盘；左键单击托盘图标同样切换显示。
- **托盘菜单**：主窗口（Alt+X）、开机自启 / 取消开机自启（文案随状态变化）、退出。
- **极小体积**：安装包 1 MiB 级，内存占用远低于官方 Electron 客户端。

## 环境要求

构建端需要三样，缺一不可（本机已具备）：

1. **Node.js**（本机 v24.19）
2. **Rust 工具链**，必须是 `x86_64-pc-windows-msvc`（GNU 工具链不被 Tauri 官方支持，托盘与 WebView2 容易出问题）
3. **Visual Studio Build Tools**，勾选「使用 C++ 的桌面开发」工作流（提供 `link.exe` 与 Windows SDK）

运行端只需要 **WebView2 Runtime**（Windows 10/11 一般随 Edge 自带）+ 可用的代理。

## 开发与打包

```bash
npm install              # 国内网络加 --registry=https://registry.npmmirror.com
npm run tauri dev        # 开发模式，直接打开 ChatGPT 网页，Rust 改动会热编译
npm run build:exe        # = tauri build --bundles nsis，只出 Windows 安装包
npm run icon             # = tauri icon assets/icon-source.png，换图标后重跑
```

`npm run build:exe` 的产物：

```
src-tauri/target/release/bundle/nsis/chatgpt-shell_0.1.1_x64-setup.exe   ← 安装包
src-tauri/target/release/chatgpt-shell.exe                                ← 免安装绿色版
```

首次构建要编译 400 多个 Rust crate，5～15 分钟属正常，不是卡死。cargo 镜像已写进项目内 `src-tauri/.cargo/config.toml`（rsproxy 稀疏索引），不动全局配置。

### 打包会踩的三个坑（本项目已修）

1. **插件版本必须 npm 侧与 Rust 侧对齐 major/minor。** `Cargo.toml` 里写 `tauri-plugin-autostart = "2.0.0-rc.1"` 时，cargo 会解析到 2.7.0，但 `tauri build` 的前置检查读的是 **Cargo.toml 字面量**，与 node_modules 里的 2.7.0 一比就报 `Found version mismatched Tauri packages` 并直接退出 —— 一个 crate 都不会编译。本项目已把 Cargo.toml 写成 `2.7.0`。
2. **`tauri build` 失败时外层 shell 的 exit code 可能是 0。** 判定成功要看 `build.log` 里有没有 `Finished` / `Bundling`，以及 `target/release/bundle/nsis/` 下有没有产物，别只看退出码。
3. **换图标后 cargo 不会重编，装进包里的还是旧图标。** `tauri-build` 没把 `icons/*.png` 声明成 `rerun-if-changed`，只改图标时日志会是 `Finished ... in 0.71s`（一个 crate 都没动），NSIS 包照样重新生成、体积还变了，很容易误判成功。实测判别办法是把 exe 里的图标抠出来看：

   ```powershell
   Add-Type -AssemblyName System.Drawing
   $i = [System.Drawing.Icon]::ExtractAssociatedIcon('src-tauri\target\release\chatgpt-shell.exe')
   $i.ToBitmap().Save('exe-icon-check.png')
   ```

   解决办法：`touch src-tauri/build.rs`（或 `cargo clean -p chatgpt-shell`）再 `npm run build:exe`，日志里要出现 `Compiling chatgpt-shell`。

## 图标

`assets/make-icon.ps1` 直接拿官方 ChatGPT “结”标识（`assets/chatgpt-mark.png`，282×320 黑字白底）重涂：按亮度反相当 alpha 通道 → 得到透明图形 → 裁紧包围盒后居中叠到圆角方块底上，产出 1024×1024 的 `assets/icon-source.png`，再交给 `npm run icon` 切成各平台尺寸。

当前默认是**官方黑白配色**：白底 + 黑结，外圈描一道 `#E2E2E2` 淡灰边（`$BorderWidth`，设 0 关闭）—— 纯白方块贴在浅色任务栏上会“化掉”，这圈边只用来保住轮廓，肉眼几乎看不出。图形占画布 72%，32×32 下结形仍可读，16×16 托盘里会偏软（这是该标识本身的宿命，不是缩放算法的问题）。

脚本顶部三个可调项：`$Invert`（`$true` 黑形 / `$false` 白形）、`$BgTop` / `$BgBottom`（两端同色即平涂；想要绿底白结就改回 `#085440 → #23CD9A` 并把 `$Invert` 置 `$false`）、`$GlyphRatio`（图形大小）。

不用 AI 生图：生成图右下角带水印，缩到 16×16 很脏。

> **商标提醒**：ChatGPT 标识归 OpenAI 所有，本机自用没问题；**若要公开分发安装包，请先换成自绘图形**（把 `assets/chatgpt-mark.png` 换掉重跑即可）。

换图标流程：替换/调整源图 → `powershell -File assets/make-icon.ps1` → `npm run icon` → **`touch src-tauri/build.rs`** → `npm run build:exe`。少最后那个 touch，cargo 认为没有变化、一个 crate 都不重编，装进包里的还是旧图标（见上文坑 3）。

## 本机安装结果

```
安装目录  C:\Users\Administrator\AppData\Local\chatgpt-shell\chatgpt-shell.exe
开始菜单  %APPDATA%\Microsoft\Windows\Start Menu\Programs\chatgpt-shell.lnk
自启项    HKCU\Software\Microsoft\Windows\CurrentVersion\Run  chatgpt-shell
```

`installMode` 用默认的 `currentUser`，无需管理员。静默安装/卸载（**不要在 Git Bash 里直接传 `/S`**，MSYS 会把它当路径改写，结果弹出图形安装界面像卡死）：

```powershell
Start-Process -FilePath "$env:LOCALAPPDATA\chatgpt-shell\uninstall.exe" -ArgumentList "/S" -Wait
Start-Process -FilePath "<bundle>\chatgpt-shell_0.1.0_x64-setup.exe" -ArgumentList "/S" -Wait
```

## 已实测通过（2026-11-05）

安装包 1.16 MiB（MD5 `4f7e172a45a2ad7db61d6e92b058bf9f`）。以下都是在本机跑过的结论，不是推断：

- 小窗正常渲染 ChatGPT 首页（“你想做什么？”+ 输入框 + 登录按钮），标题栏图标是新的黑白结。
- **Alt+X 全局唤起有效**：`scripts/test-hotkey.ps1` 用 `keybd_event` 注入 Alt+X，同一个 HWND 的 `IsWindowVisible` 走完 True → False → True。脚本里注释了为什么注入等价于真人按键（`RegisterHotKey` 对合成按键同样响应）。
- 关窗后进程常驻托盘；`autostart.flag` 由安装写入、首启后被消费删除，注册表 `...\Run\chatgpt-shell` 落地。
- 与 doubao-shell、deepseek-shell **三壳共存**，三个进程同时在跑，自启项三条互不覆盖。
- 窗口截图用 `scripts/capture-window.ps1`（按 HWND 的 `GetWindowRect` 做 `CopyFromScreen`）；判显隐别用 `Get-Process.MainWindowHandle`，主窗口隐藏后它会改指到进程里另一个顶层窗口。

## 快捷键说明

`Alt+X` 是全局热键，会**抢占**该组合。选它而不是更顺手的 `Alt+G`，是因为本机 doubao-shell 已占用 `Alt+D`，而 `Alt+X` 在浏览器 / 资源管理器 / Office 里几乎没有默认行为，抢占面最小。想换键只改 `src-tauri/src/lib.rs` 顶部：

```rust
const SHORTCUT: &str = "alt+x";
const SHORTCUT_LABEL: &str = "Alt+X";
```

同时把下面的 `shortcut.matches(Modifiers::ALT, Code::KeyX)` 改成对应按键码。

## 说明与限制

- 这是 ChatGPT 网页版的**外壳**，账号、会话、模型能力全部由 `chatgpt.com` 提供；离线、代理失效、页面改版都会直接影响显示。
- 未配置代码签名，首次运行 Windows SmartScreen 可能弹警告，点「仍要运行」即可。
- 未引入 single-instance 插件，重复启动会出现两个托盘图标；需要时加 `tauri-plugin-single-instance` 即可。
- 移动端（iOS/Android）未验证，本项目只按 Windows 交付。
