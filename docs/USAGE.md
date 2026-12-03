# 使用与安装

本文是 `dev_env` 的使用说明。README 只保留入口和概览。

## 1. 仓库提供什么

每个平台安装以下工具：

- Neovim 0.12.x
- tmux（macOS 和 Ubuntu 24.04 的在线/离线安装均使用固定 3.8 自包含二进制）
- zsh（macOS 系统自带；Ubuntu 通过 apt 安装）
- Starship prompt
- MesloLGSNerdFont（Regular/Bold/Italic/BoldItalic）
- ripgrep（`rg`）
- fd
- fzf
- git（`lazy.nvim` 引导和插件安装需要）
- `tree-sitter` CLI（编译公式 parser）
- Node.js（仅构建公式 parser 时需要，不是 Neovim 运行时依赖）

并把仓库根目录的 `nvim/`、`tmux/`、`shell/` 链接或复制到对应配置目录：

```text
~/.config/nvim       -> <repo>/nvim
~/.config/tmux/tmux.conf -> <repo>/tmux/tmux.conf
~/.zshrc             -> <repo>/shell/zshrc
~/.config/starship.toml -> <repo>/shell/starship.toml
```

Neovim 插件由 `nvim/scripts/install-plugins.sh` 安装；公式所需 `latex` parser 由 `nvim/scripts/build-latex-parser.sh` 编译。

当前支持：

| 平台 | 联网安装 | 离线安装 |
|---|---|---|
| Ubuntu 24.04 | 支持 | 支持 |
| macOS（Apple Silicon / Intel） | 支持 | 支持 |
| Windows | 待实现 | 待实现 |

## 2. 联网安装

### 2.1 Ubuntu 24.04

```sh
git clone git@github.com:MistSun-Chen/dev_env.git
cd dev_env
bash platforms/linux/ubuntu/24.04/install.sh
exec "$SHELL" -l
```

只安装工具、不接管 Neovim/tmux/shell 配置（也不会安装插件/公式 parser）：

```sh
bash platforms/linux/ubuntu/24.04/install.sh --skip-config
```

只跳过 shell 配置，保留 Neovim/tmux 配置：

```sh
bash platforms/linux/ubuntu/24.04/install.sh --skip-shell
```

容器/CI 中允许 root：

```sh
bash platforms/linux/ubuntu/24.04/install.sh --allow-root --skip-config
```

Ubuntu 24.04 默认源码构建 tmux 3.8，不使用 apt 的 tmux 3.4。安装后新开的 tmux server 使用 3.8；已在运行的旧 server 不会自动切换，退出旧 session 后重启即可，不要 kill server。

如果旧 server 是 3.4，用 `~/.local/bin/tmux`（3.8）执行 `attach` 可能报
`open terminal failed: not a terminal`；这不是 SSH/TTY 问题，而是旧 server 不认识
新 client 的终端 fd 传递。先用 `/usr/bin/tmux attach -t <session>` 进入旧 session，
不要 kill server。

如果机器以前装过系统的 tmux，`/usr/bin/tmux` 3.4 不会被自动卸载；`~/.local/bin/tmux` 在 PATH 中优先。旧 3.4 session 还需要 attach 时先不要卸载 `/usr/bin/tmux`，否则会失去同版本 client；确认旧 session 都结束后再手动执行 `sudo apt remove tmux`。

### 2.2 macOS

要求已安装 [Homebrew](https://brew.sh/) 和 Xcode Command Line Tools（默认构建 tmux 3.8）。

```sh
git clone git@github.com:MistSun-Chen/dev_env.git
cd dev_env
bash platforms/macos/install.sh
exec "$SHELL" -l
```

只安装工具、不接管 Neovim/tmux/shell 配置（也不会安装插件/公式 parser）：

```sh
bash platforms/macos/install.sh --skip-config
```

只跳过 shell 配置，保留 Neovim/tmux 配置：

```sh
bash platforms/macos/install.sh --skip-shell
```

macOS 默认构建固定 3.8 自包含 tmux，在线安装和离线包使用同一版本。想改用 Homebrew 的 tmux（要求 >=3.8）：

```sh
bash platforms/macos/install.sh --brew-tmux
```

`--pinned-tmux` 保留为兼容参数，等同于默认行为。

两个平台的在线安装器默认安装 `python,cpp,bash` LSP。只装其中一部分或跳过：

```sh
bash platforms/linux/ubuntu/24.04/install.sh --lsp python,bash
bash platforms/macos/install.sh --lsp none
```

安装后新开的 tmux server 使用 3.8；已在运行的 server 保持旧版本，退出旧 session 后重启即可，不要 kill server。旧 server 是 Homebrew 3.5a 等旧版本时，3.8 client 执行 `attach` 可能报 `open terminal failed: not a terminal`；用启动旧 server 的 tmux 二进制 attach（例如旧 Homebrew 路径 `$(brew --prefix tmux)/bin/tmux`，或旧的 `~/.local/opt/tmux-<ver>/bin/tmux`），旧 session 结束前不要 `brew uninstall tmux`。macOS 没有 `/usr/bin/tmux`，不要照搬 Ubuntu 的命令。

### 2.3 安装脚本做了什么

Ubuntu：

- apt 安装 `ca-certificates`、`curl`、`git`、`ripgrep`、`fd-find`、`gcc`、`libc6-dev`、`make`、`bison`、`libncurses-dev`、`libncurses6`、`libncursesw6`、`libtinfo6`、`pkg-config`、`file`、`binutils`、`unzip`、`nodejs`、`zsh`、`ncurses-term`、`xz-utils`；不安装 apt 的 `tmux`；
- 默认安装 `python,cpp,bash` LSP：需要时补 apt `npm`、`clangd`、`g++`，并调用 `nvim/scripts/install-lsp.sh`；`--lsp none` 跳过，`--lsp python,bash` 只装指定项；
- 源码构建 tmux 3.8，安装到 `~/.local/opt/tmux-3.8`，链接 `~/.local/bin/tmux`；
- 补 `~/.local/bin/fd -> fdfind`；
- 从官方 release 安装 Neovim 0.12.3、fzf 0.74.5、tree-sitter 0.27.1、Starship 1.27.0、mermaid-ascii 1.6.2，并校验 SHA256；
- 安装 Meslo Nerd Font 的四个样式到 `~/.local/share/fonts`；
- 备份并链接 `~/.config/nvim`、`~/.config/tmux/tmux.conf`、`~/.zshrc`、`~/.config/starship.toml`；
- 创建 `~/.zshrc.local`（不存在时，权限 600）；
- 调用 `nvim/scripts/install-plugins.sh` 安装插件，调用 `build-latex-parser.sh` 编译公式 parser。

macOS：

- 缺失时用 Homebrew 安装 `ripgrep`、`fd`、`git`、`node`；
- 默认用固定源码构建 tmux 3.8，安装到 `~/.local/opt/tmux-3.8`；`--brew-tmux` 时改用 Homebrew >=3.8；
- 从官方 release 安装 Neovim 0.12.3、fzf 0.74.5、tree-sitter 0.27.1、Starship 1.27.0、mermaid-ascii 1.6.2，并校验 SHA256；
- 安装 Meslo Nerd Font 的四个样式到 `~/Library/Fonts`；
- 默认调用 `nvim/scripts/install-lsp.sh` 安装 `python,cpp,bash` LSP；`--lsp none` 跳过，`--lsp python,bash` 只装指定项；
- 备份并链接 `~/.config/nvim`、`~/.config/tmux/tmux.conf`、`~/.zshrc`、`~/.config/starship.toml`；
- 创建 `~/.zshrc.local`（不存在时，权限 600）；
- 调用 `nvim/scripts/install-plugins.sh` 安装插件，调用 `build-latex-parser.sh` 编译公式 parser。

已有配置会备份为：

```text
~/.config/nvim.bak.YYYYMMDD-HHMMSS
~/.config/tmux/tmux.conf.bak.YYYYMMDD-HHMMSS
~/.zshrc.bak.YYYYMMDD-HHMMSS
~/.config/starship.toml.bak.YYYYMMDD-HHMMSS
~/.config/ghostty/config.bak.YYYYMMDD-HHMMSS
```


## 3. Neovim 插件与 Markdown 预览

### 3.1 插件安装

插件清单在 `nvim/lua/config/plugins.lua`。lazy.nvim 自身由 `nvim/lua/config/lazy.lua` 引导并固定 commit；其他插件的实际 revision 由 `nvim/lazy-lock.json` 固定。单独安装：

```sh
bash nvim/scripts/install-plugins.sh
```

只检查，不访问网络（离线安装/CI 用）：

```sh
bash nvim/scripts/install-plugins.sh --check
```

脚本会检查 `nvim`、`git`、`fzf`，执行 `nvim --headless "+Lazy! install"`，并验证：

- `lazy.nvim`
- `which-key.nvim`
- `gitsigns.nvim`
- `fzf-lua`
- `markview.nvim`
- `grug-far.nvim`
- `neo-tree.nvim` 及其依赖 `nui.nvim`、`plenary.nvim`
- `nvim-lspconfig`、`lazydev.nvim`
- `catppuccin` 配色插件

插件安装位置：

```text
~/.local/share/nvim/lazy/lazy.nvim
~/.local/share/nvim/lazy/which-key.nvim
~/.local/share/nvim/lazy/gitsigns.nvim
~/.local/share/nvim/lazy/fzf-lua
~/.local/share/nvim/lazy/markview.nvim
~/.local/share/nvim/lazy/grug-far.nvim
~/.local/share/nvim/lazy/neo-tree.nvim
~/.local/share/nvim/lazy/nui.nvim
~/.local/share/nvim/lazy/plenary.nvim
~/.local/share/nvim/lazy/nvim-lspconfig
~/.local/share/nvim/lazy/lazydev.nvim
~/.local/share/nvim/lazy/catppuccin
```

`lazy-lock.json` 位于配置目录，软链接模式下就是仓库的 `nvim/lazy-lock.json`，需要提交到 git。lazy.nvim 自身固定到 `nvim/lua/config/lazy.lua` 中的 commit，升级时修改该常量并删除旧插件目录后重新启动。

按 `<leader>` 后停顿约 250ms，which-key 会弹出当前可用的分组和键位说明；继续按 `f`、`b`、`g`、`l`、`s` 等前缀可以逐级查看。忘记某个快捷键时，先按 `<leader>` 比翻文档更快。

不以 `<leader>` 开头的键位：按 `g`、`]`、`[` 后停顿查看前缀下的按键；按 `<leader>?` 查看当前 buffer 的全部键位，包括 LSP 和 gitsigns 的 buffer-local 键位。

打开 Git 仓库中的文件后，gitsigns 会在行号左侧标记新增、修改和删除。常用操作：`]c` / `[c` 跳 hunk，`<leader>gp` 预览，`<leader>gs` 暂存当前 hunk，`<leader>gr` 丢弃，`<leader>gb` 查看 blame，`<leader>gd` 打开 diff。visual 选中多行后按 `<leader>gs` / `<leader>gr` 可只处理选区。

### 3.2 公式 parser

Neovim 0.12 不自带 `latex` Tree-sitter parser。markview 渲染公式前需要：

```sh
bash nvim/scripts/build-latex-parser.sh
```

依赖：

- `tree-sitter` CLI 0.27.1
- C 编译器（macOS `cc`，Ubuntu `gcc`）
- Node.js（只用于 `tree-sitter generate`，不是 Neovim 运行时依赖）

parser 安装到：

```text
${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/parser/latex.so
```

### 3.3 搜索与替换

| 键位/命令 | 功能 |
|---|---|
| `<leader>fg` | 全局搜索；可输入 `query -- *.lua '!vendor/*'` 限定/排除文件 |
| `<leader>fc` | 当前 buffer 搜索 |
| `<leader>fw` | 搜索光标下单词 |
| `<leader>fv` | visual 模式搜索选中文本 |
| `<leader>fs` | 按路径 + glob 搜索，`!` 开头排除 |
| `<leader>sr` | 搜索并替换（grug-far）；visual 模式限制在选区内 |
| `<leader>sR` | 当前文件搜索并替换 |

grug-far 内部：`<Tab>` 切换输入框，`<Space>r` 执行 Replace，`<Space>c` 关闭，`<Space>i` 预览；Paths 是搜索路径，Files Filter 是文件 glob，Flags 是额外 rg 参数。`<Esc>` 只退出插入模式，不关闭 grug-far。

完整键位速查见 [`nvim/keymaps.md`](../nvim/keymaps.md)。

### 3.4 文件树

| 键位/命令 | 功能 |
|---|---|
| `<leader>et` | 打开/关闭文件树（explorer toggle），打开时定位当前文件 |

文件树使用 neo-tree.nvim，默认在左侧显示文件系统；支持 Git 状态、诊断，外部改动会通过 libuv 自动刷新。切换 buffer 时文件树会跟随当前文件。

- `/`：neo-tree 的递归模糊过滤（不是 fzf）；`<C-j>` / `<C-k>`（或 `<C-n>` / `<C-p>` / 方向键）移动，`<Enter>` 打开。大项目里慢的话可以用 `f`，输入完按 Enter 才过滤。
- 宽度默认 32；路径层级变深时会自动加宽，只增不减，不会自动缩回。
- 文件树窗口内用 `?` 查看完整键位，`q` 关闭。

### 3.5 Buffer 与 tabline

| 键位/命令 | 功能 |
|---|---|
| `<leader>bs` | 按 buffer 名称/路径过滤并切换（不搜内容） |
| `<leader>bn` / `<leader>bp` | 下一个 / 上一个 buffer |
| `<leader>bd` | 关闭当前 buffer |

顶部 tabline 显示已打开文件，当前 buffer 高亮，修改过的文件显示 `+`；左键点击标签可切换。

### 3.6 LSP

当前启用 Lua（`lua_ls`）、Python（`pyright`）、Bash（`bashls`）、C/C++（`clangd`）。插件由 lazy.nvim 安装；在线安装器默认安装 `python,cpp,bash` 三个 LSP，`lua_ls` 仍需手动安装，离线包不包含这些 server（macOS 的 `clangd` 通常由 Xcode Command Line Tools 提供）。

| 语言 | server | 可执行文件 |
|---|---|---|
| Lua | `lua_ls` | `lua-language-server` |
| Python | `pyright` | `pyright-langserver` |
| Bash | `bashls` | `bash-language-server` |
| C / C++ | `clangd` | `clangd` |

检查本机 server 和 C/C++ 工具链：

```sh
bash nvim/scripts/check-lsp.sh
```

手动安装 `lua-language-server`（Apple Silicon macOS 示例）：

```sh
mkdir -p ~/.local/opt/lua-language-server-3.19.2 ~/.local/bin
curl -L -o /tmp/lua-language-server.tar.gz \
  https://github.com/LuaLS/lua-language-server/releases/download/3.19.2/lua-language-server-3.19.2-darwin-arm64.tar.gz
tar -xzf /tmp/lua-language-server.tar.gz -C ~/.local/opt/lua-language-server-3.19.2
rm -f ~/.local/bin/lua-language-server
cat > ~/.local/bin/lua-language-server <<'EOF'
#!/bin/sh
exec "$HOME/.local/opt/lua-language-server-3.19.2/bin/lua-language-server" "$@"
EOF
chmod +x ~/.local/bin/lua-language-server
lua-language-server --version
```

Linux / Intel Mac 换成对应平台的压缩包；确保 `~/.local/bin` 在 `PATH` 中。

> 不要直接建符号链接：LuaLS 的 bootstrap 二进制按自身路径查找 `main.lua`，符号链接会去 `~/.local/bin/main.lua` 找而失败；用上面的绝对路径 wrapper。

Python、Bash 和 C/C++ 的 LSP 可以一次安装：

```sh
bash nvim/scripts/install-lsp.sh --components python,cpp,bash
# 或 --components python,bash
# 或 --none
```

在线安装器默认安装 `python,cpp,bash`；`--lsp none` 跳过，`--lsp python,bash` 只装指定项。脚本把 pyright/bashls 安装到 `~/.local/opt`，不使用 `npm -g`；clangd 在 macOS 使用 Xcode CLT，在 Ubuntu 使用 apt 并补 g++。需要 Node.js >= 18 和 npm；Ubuntu 在线安装器会按需安装 apt 的 npm。

Pyright 会按 `pyrightconfig.json`、`pyproject.toml` 等识别项目；虚拟环境可用 `:LspPyrightSetPythonPath /path/to/venv/bin/python` 指定。Bash 的 shellcheck 诊断需要本机安装 `shellcheck`（macOS `brew install shellcheck`，Ubuntu `sudo apt install shellcheck`）；没有它时补全和悬停仍然可用。

C/C++ 使用 `clangd`。macOS 安装 Xcode Command Line Tools 后通常已有 `/usr/bin/clangd`；Linux 可用 `sudo apt install clangd`，或安装 LLVM。

Ubuntu 24.04 的注意点：

- Ubuntu 在线安装器默认安装 `clangd`，并在需要时补 `g++`/C++ 标准库头文件；不需要 C/C++ 时用 `--lsp python,bash` 或 `--lsp none` 跳过。
- 最小系统/离线安装可能连 C 编译器都没有。此时 clangd 可能能启动，但找不到 `<stdio.h>` 等头文件；补装 `sudo apt install clangd gcc g++ libc6-dev` 或 `build-essential`。
- 纯离线机器无法 `apt install`：要么在离线包里预装 clangd 和编译器，要么暂时不用 C/C++ LSP。
- 运行 `bash nvim/scripts/check-lsp.sh` 查看缺少的 server、编译器和头文件。

为了让 clangd 正确解析项目，建议在项目根目录提供 `compile_flags.txt`，或用 CMake 生成 `compile_commands.json`：

```sh
cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
ln -sf build/compile_commands.json compile_commands.json
```

没有编译数据库时仍可用基础补全和跳转，但系统头文件、宏和第三方库的解析可能不完整。clangd 额外提供 `:LspClangdSwitchSourceHeader`（源文件/头文件切换）和 `:LspClangdShowSymbolInfo`（查看符号信息）。

| 键位 | 功能 |
|---|---|
| `gd` | 跳转定义 |
| `K` | 悬停文档 |
| `grn` | 重命名 |
| `grr` | 查看引用 |
| `gri` | 查看实现 |
| `gra` | code action |
| `grt` | 类型定义 |
| `grx` | 执行 code lens（server 支持时） |
| `gO` | 当前文件符号（quickfix） |
| `<C-s>` | 插入模式签名帮助 |
| `[d` / `]d` | 上一个/下一个诊断 |
| `<leader>ld` | 当前文件诊断列表 |
| `<leader>ls` | 当前文件符号列表 |

助记：`g` = go，`r` = LSP 默认映射固定前缀，第三个字母是动作首字母；`grr` = `g` + `r` + **r**eferences，`gO` 的 `O` = **O**utline。`grr` 打开 quickfix；引用列表操作、自动修复和补全排序等细节见 [`nvim/keymaps.md`](../nvim/keymaps.md)。

Lua、Python、Bash、C/C++ 共用同一套键位。补全由 Neovim 原生 `vim.lsp.completion` 提供：`<C-n>` / `<C-p>` 选择，`<C-y>` 接受，`<C-x><C-o>` 手动触发；补全顺序由 server 决定，Neovim 不按选择频率学习。诊断默认行内显示；自动修复用 `gra` 选择 code action，目前没有保存时自动修复。

LuaLS 首次打开项目需要索引，索引完成前 `K` 可能暂时没有结果；`grn` 只对可重命名的符号生效，`gra` 只在当前位置有 code action 时才有内容，这两类提示不一定是配置错误。`grn` 对局部变量只改当前作用域，对模块字段/导出函数可能跨文件修改 LSP 引用；建议先用 `grr` 看引用范围。

`gra` 示例：写 `local x = missing_name`，等出现未定义全局诊断后，把光标放到 `missing_name` 上按 `gra`，会出现 `Mark missing_name as defined global`、`Disable diagnostics on this line` 等选项。

### 3.7 终端

`<leader>tt` 打开/隐藏底部 12 行终端，使用 Neovim 原生 `:terminal`，不需要额外插件。

- 第一次打开：在底部创建终端并进入插入模式；
- 终端插入模式：按 `<C-\><C-n>` 回到 normal；
- 终端 normal 模式：按 `<leader>tt` 或 `q` 隐藏；
- 隐藏后 shell 进程继续运行，再按 `<leader>tt` 回到同一个终端；
- 要结束 shell，在终端里输入 `exit`。

终端 buffer 不会出现在 tabline，也不会替换当前编辑文件。配置在 `nvim/lua/config/terminal.lua`。

### 3.8 Markdown 预览

打开 Markdown 文件后：

| 键位/命令 | 功能 |
|---|---|
| `<leader>mt` | Markdown 标题目录选择器 |
| `<leader>mp` / `:Markview Toggle` | Markdown 预览开关（所有已附加 buffer） |
| `:Markview toggle` | 只开关当前 buffer 的预览 |
| `<leader>ms` / `:Markview splitToggle` | 分屏预览 |
| `<leader>ma` | Mermaid ASCII 混合预览开关（normal 显示，insert/visual 隐藏） |
| `<leader>mb` | Mermaid ASCII 宽图查看（split 内可横向滚动） |
| `<leader>tc` / `:FzfLua colorschemes` | 切换 Catppuccin 变体 |

默认配色是 `catppuccin-mocha`；配色切换只在当前 Neovim 会话生效。

能力与限制：

- 标题、表格、代码块、引用、链接在 buffer 内渲染；
- `$...$` / `$$...$$` 由 markview 转成 Unicode 近似公式；
- `mermaid` 代码块在 normal 模式折叠并显示 `mermaid-ascii` 图，insert/visual 显示源码；
- Markdown 本地图片按链接文本显示，不显示图片像素；
- 公式不是 TeX 排版，复杂公式可能不理想。

### Mermaid ASCII 混合预览

- normal：Mermaid 源码折叠，只显示 ASCII 图；
- insert / visual / command：展开源码，清除 ASCII；
- `<leader>ma`：开关混合预览；
- `<leader>mb`：当前块在 split 中查看完整 ASCII，`wrap=false`，`h/l`、`zh/zl`（`zL` 半屏）横向滚动，`q` 关闭；
- 只依赖外部 `mermaid-ascii`，不依赖浏览器、图片协议或 Neovim 插件。

安装：

```sh
bash nvim/scripts/install-mermaid-ascii.sh
```

平台在线安装器会自动调用该脚本；离线包内置对应平台的 `mermaid-ascii`，安装时不需要网络。

`mermaid-ascii` 不还原样式，只适合看结构；需要真图请使用外部渲染器。渲染目前是同步的，超大文件/图在 normal 或 resize 时可能短暂阻塞。

## 4. 离线安装

离线包不提交到仓库；在联网机器上生成，再拷到离线机器。

离线包目前不包含 LSP server（pyright/clangd/bash-language-server）；需要时在目标机联网运行在线安装器 `--lsp python,cpp,bash`，或按 `nvim/README.md` 手动安装。

### 4.1 Ubuntu 24.04

在联网 Ubuntu 24.04 上：

```sh
cd platforms/linux/ubuntu/24.04/offline
bash download.sh
```

下载端会安装 `make`、`bison`、`libncurses-dev` 等工具并构建 tmux 3.8；离线目标端不需要编译器和构建依赖。

产物：

```text
offline/dist/
offline/dev_env-ubuntu-24.04-<arch>.tar.gz
```

把压缩包拷到离线 Ubuntu 24.04：

```sh
tar -xzf dev_env-ubuntu-24.04-<arch>.tar.gz
cd dev_env-ubuntu-24.04-<arch>
bash install.sh
```

说明：

- 离线包包含 apt deb（含 `zsh`、`ncurses-term`、`xz-utils`、`libncurses6`、`libncursesw6`、`libtinfo6`）、自包含 `tmux-bin` 3.8、Neovim、fzf、tree-sitter、Starship、mermaid-ascii、`2clip`、Meslo 字体、Neovim/tmux/shell 配置、Neovim 插件、预编译 `latex.so` 和 `SHA256SUMS`；
- 安装使用 `dpkg -i` + `dpkg --configure -a`，不访问网络；
- 下载端和目标端必须同为 Ubuntu 24.04、同一架构（`x86_64` / `arm64`）；
- `download.sh` 会递归收集完整依赖闭包，不按构建机已安装包裁剪；目标按干净的 Ubuntu 24.04 处理。仍建议在干净的 `ubuntu:24.04` 容器中生成。
- 安装时把配置复制到 `~/.local/share/dev_env/config/` 再链接，删除解压后的离线包不会让配置变成悬空软链接；
- `--skip-config` 只安装工具，不修改已有 Neovim 插件或 `latex.so`；
- 如果输出目录非空且不是 dev_env 离线包，`download.sh` 会拒绝覆盖；确认后加 `--force`。

只生成目录、不打包：

```sh
bash download.sh --no-tar --output /tmp/dev_env-offline
```

### 4.2 macOS

在联网 Mac 上（构建机需要 Node.js、Xcode Command Line Tools 和 `make`，仅用于编译 latex parser 和自包含 tmux；目标机不需要）：

```sh
cd platforms/macos/offline
bash download.sh
```

产物：

```text
offline/dist/
offline/dev_env-macos-<arch>.tar.gz
```

把压缩包拷到离线 Mac：

```sh
tar -xzf dev_env-macos-<arch>.tar.gz
cd dev_env-macos-<arch>
bash install.sh
```

说明：

- 离线包包含 Neovim、fzf、ripgrep、fd、tree-sitter、tmux 3.8 自包含二进制、Starship、mermaid-ascii、`2clip`、Meslo 字体、Neovim/tmux/shell 配置、Neovim 插件、预编译 `latex.so` 和 `SHA256SUMS`；
- 不包含 Homebrew、编译器和 git；macOS 通常已有 Xcode Command Line Tools 提供的 `git`；
- Apple Silicon 和 Intel 的包不能混用；
- 安装到 `~/.local/opt/`，命令链接到 `~/.local/bin/`；
- 配置会复制到 `~/.local/share/dev_env/config/` 再链接，删除解压后的离线包不会让 `~/.zshrc`、`~/.config/nvim` 等变成悬空软链接；
- `--skip-config` 只安装工具，不修改已有 Neovim 插件或 `latex.so`；
- 输出目录非空且不是 dev_env 离线包时，`download.sh` 会拒绝覆盖；确认后加 `--force`。

## 5. 验证

安装完成后：

```sh
nvim --version | head -1
tmux -V
zsh --version
starship --version
rg --version | head -1
fd --version
fzf --version
git --version
mermaid-ascii --help >/dev/null && echo "mermaid-ascii OK"
```

预期：

- `nvim` 为 `v0.12.3`
- `fzf` 为 `0.74.5`
- `tmux` 在 macOS 和 Ubuntu 24.04 均为 3.8（在线/离线同一自包含构建）
- `zsh` 为 5.9（macOS 系统自带；Ubuntu 由 apt 安装）
- `starship` 为 `1.27.0`
- `mermaid-ascii` 1.6.2，`--help` 正常退出
- `rg`、`fd`、`git` 正常输出版本

验证配置：

```sh
nvim --headless "+lua print(vim.o.number, vim.o.relativenumber, vim.o.ignorecase, vim.o.smartcase, 'mouse=[' .. vim.o.mouse .. ']', 'clipboard=[' .. vim.o.clipboard .. ']', 'has_clipboard=' .. vim.fn.has('clipboard'), vim.o.shortmess:find('I') ~= nil)" +qa
```

期望：

```text
true true true true mouse=[] clipboard=[] has_clipboard=1 true
```

`has_clipboard=1` 在 macOS 来自 `pbcopy`/`pbpaste`；在 SSH/无 GUI 的 Linux 上来自 OSC 52 回退。

验证插件与公式 parser：

```sh
nvim --headless "+lua assert(pcall(require,'lazy')); assert(pcall(require,'fzf-lua')); assert(pcall(require,'markview')); assert(pcall(require,'grug-far')); assert(pcall(require,'neo-tree')); assert(vim.treesitter.language.add('latex')); assert(vim.fn.maparg('<leader>et','n') ~= ''); assert(vim.fn.maparg('<leader>er','n') == ''); assert(vim.lsp.config ~= nil); assert(vim.fn.maparg('<leader>ld','n') ~= ''); assert(vim.fn.maparg('<leader>ls','n') ~= '')" +qa
```

交互检查：

```vim
:set number? relativenumber? ignorecase? smartcase? mouse? shortmess?
```

- normal / insert 模式按方向键，应出现 `Use h/l/k/j` 提示；
- `Q` 保留 Neovim 默认行为，没有被禁用。

验证 tmux/shell 配置：

```sh
ls -l ~/.config/tmux/tmux.conf ~/.zshrc ~/.config/starship.toml
zsh -n ~/.zshrc
tmux -L dev-env-check -f ~/.config/tmux/tmux.conf new-session -d -s check
tmux -L dev-env-check show-options -gv mouse
tmux -L dev-env-check show-options -gv set-clipboard
tmux -L dev-env-check show-options -gv allow-passthrough
tmux -L dev-env-check show-options -gv terminal-features
tmux -L dev-env-check list-keys -T prefix h
tmux -L dev-env-check send-keys -t check exit Enter
```

`mouse` 应为 `off`，`set-clipboard` 应为 `on`，`allow-passthrough` 应为 `off`，
`terminal-features` 应包含 `clipboard`，`h` 对应 `select-pane -L`。测试使用独立
socket，不要对默认 tmux server 执行 `kill-server`。

## 6. PATH

`nvim`、`fzf`、`fd`、`tmux`、`starship`（macOS 离线包还有 `rg`）会链接到 `~/.local/bin`。如果命令找不到：

```sh
echo "$PATH"
command -v nvim
command -v tmux
command -v starship
```

确保 `~/.local/bin` 在 `/usr/bin` 前面。`dev_env` 的 `shell/options.zsh` 会自动把
`~/.local/bin` 放到 PATH 前面；如果使用 `--skip-shell` 或 `--skip-config`，需要手动加：

```sh
export PATH="$HOME/.local/bin:$PATH"
```

macOS 如果已有 `/usr/local/bin/nvim`，它可能优先于 `~/.local/bin` 被解析；安装脚本会打印实际 `nvim` 版本。

## 7. 修改版本

各平台的版本和校验和在：

- Ubuntu：`platforms/linux/ubuntu/24.04/versions.env`
- macOS：`platforms/macos/versions.env`
- 公式 parser：`nvim/scripts/versions.env`

修改 `NVIM_VERSION` / `FZF_VERSION` / `RG_VERSION` / `FD_VERSION` / `TREE_SITTER_VERSION` / `TMUX_VERSION` / `STARSHIP_VERSION` / `MERMAID_ASCII_VERSION` / `NERD_FONT_VERSION` 时，必须同步更新对应的 SHA256，否则下载会校验失败。修改 tree-sitter-latex 版本时，同步更新 `nvim/scripts/versions.env` 中的 URL/commit/SHA256，并重新生成离线包。`mermaid-ascii` 的版本在 `nvim/scripts/versions.env` 和两个平台的 `versions.env` 中都有固定值，升级时三处要一起改。

也可以在运行时覆盖：

```sh
NVIM_VERSION=0.12.3 NVIM_SHA256=<sha256> \
  bash platforms/linux/ubuntu/24.04/install.sh
```

覆盖 `NVIM_VERSION` 时必须同时提供 `NVIM_SHA256`；安装器不会再跳过校验。

## 8. 回滚

恢复配置：

```sh
rm ~/.config/nvim
mv ~/.config/nvim.bak.YYYYMMDD-HHMMSS ~/.config/nvim

rm ~/.config/tmux/tmux.conf
mv ~/.config/tmux/tmux.conf.bak.YYYYMMDD-HHMMSS ~/.config/tmux/tmux.conf

rm ~/.zshrc
mv ~/.zshrc.bak.YYYYMMDD-HHMMSS ~/.zshrc
rm ~/.config/starship.toml
mv ~/.config/starship.toml.bak.YYYYMMDD-HHMMSS ~/.config/starship.toml
# ~/.zshrc.local 是用户数据，不要删除
```

删除用户目录安装：

```sh
rm -rf ~/.local/opt/nvim-0.12.3 ~/.local/opt/fzf-0.74.5
rm -rf ~/.local/opt/tree-sitter-0.27.1
rm -rf ~/.local/opt/tmux-3.8 ~/.local/opt/starship-1.27.0
rm -rf ~/.local/opt/mermaid-ascii-1.6.2
rm -rf ~/.local/opt/pyright-1.1.414 ~/.local/opt/bash-language-server-5.6.0
rm -f ~/.local/bin/nvim ~/.local/bin/fzf ~/.local/bin/tree-sitter
rm -f ~/.local/bin/tmux ~/.local/bin/starship ~/.local/bin/mermaid-ascii
rm -f ~/.local/bin/2clip ~/.local/bin/pyright-langserver ~/.local/bin/bash-language-server ~/.local/bin/clangd

# 插件和公式 parser
rm -rf ~/.local/share/nvim/lazy
rm -f ~/.local/share/nvim/site/parser/latex.so
rm -rf ~/.local/share/dev_env

# 只有 ~/.config/nvim 是普通目录时才删；如果仍链接到 dev_env，
# 这会删掉仓库里的 nvim/lazy-lock.json。
if [ ! -L ~/.config/nvim ]; then
  rm -f ~/.config/nvim/lazy-lock.json
fi
```

macOS 离线包还会安装：

```sh
rm -rf ~/.local/opt/ripgrep-* ~/.local/opt/fd-*
rm -f ~/.local/bin/rg ~/.local/bin/fd
```

Ubuntu 的 apt 包：

```sh
sudo apt remove ripgrep fd-find git curl zsh
```

## 9. 常见问题

### 9.1 GitHub 下载失败

脚本需要访问 GitHub。配置代理后重试：

```sh
export HTTPS_PROXY=http://127.0.0.1:7897
export HTTP_PROXY=http://127.0.0.1:7897
```

### 9.2 Ubuntu apt 很慢

脚本使用 `Acquire::ForceIPv4`；如果仍然慢，检查软件源或代理。离线安装可以完全绕过这个问题。

### 9.3 `nvim` 版本不是 0.12.3

检查 PATH 顺序：

```sh
command -v nvim
~/.local/bin/nvim --version
```

如果系统里有旧版 `/usr/bin/nvim` 或 `/usr/local/bin/nvim`，把 `~/.local/bin` 放到 PATH 前面。

### 9.4 离线包架构不匹配

离线包里的 tarball 和 deb 都是架构相关的。Apple Silicon / Intel、x86_64 / arm64 不能混用；安装脚本会检查 `manifest.txt` 并报错。

### 9.5 tmux 还是旧配置

安装器不会 kill 正在运行的 tmux server。执行：

```sh
tmux source-file "${XDG_CONFIG_HOME:-$HOME/.config}/tmux/tmux.conf"
```

或者在 tmux 里按 `C-b r`。或者新开一个 server/session。旧 `~/.tmux.conf` 会被备份并移走，避免覆盖 XDG 配置。

### 9.6 Ubuntu 新开终端还是 bash

安装器不自动 `chsh`。执行：

```sh
chsh -s "$(command -v zsh)"
```

然后重新登录。也可以先在终端 profile 里把启动命令设为 `zsh`。

### 9.7 Prompt 图标显示成方块

终端没有选中 dev_env 安装的 `MesloLGS Nerd Font`。字体安装后，仍需在 iTerm2/Terminal/GNOME Terminal/Kitty 等的 profile 里手动选择字体；详见 `shell/terminal/README.md`。

## 10. tmux、shell 与主题

### 10.1 tmux

- 键位：`C-b h/j/k/l` 切 pane，`C-b H/J/K/L` 调分割线，`C-b z` 最大化，
  `C-b Tab` 上一个 window。
- 鼠标：tmux 不接管鼠标（`mouse off`），拖选由终端处理。
- 剪贴板：SSH/远程 Linux 统一 OSC 52；tmux 只转发 OSC 52 写（`set-clipboard on`、`terminal-features ',*:clipboard'`），`allow-passthrough` 保持 `off`。tmux 不定义 copy-mode 键位；SSH + tmux 下 `<leader>p` 提示使用终端粘贴；终端支持列表和替换要求见 [`CLIPBOARD.md`](./CLIPBOARD.md)。
- 配置：`tmux/README.md`。
- 本地覆盖：`~/.tmux.local.conf`（默认不存在）。

### 10.2 shell

- `~/.zshrc` 链接到 `dev_env/shell/zshrc`。
- 命令行光标：`Ctrl-A` / `Ctrl-E` 到行首/行尾；终端支持时也可用 `Home` / `End`
  （Mac 笔记本 `Fn+←` / `Fn+→`）。
- 复制到系统剪贴板：`2clip`（安装到 `~/.local/bin/2clip`），例如
  `printf '%s' text | 2clip`、`realpath <file> | 2clip`、`2clip -c '...'`。
- `2clip` 始终走 OSC 52，本地 macOS 也不再回退 `pbcopy`；Neovim 的剪贴板策略不变。
- 机器相关路径、代理、密钥、nvm/uv/Docker/OpenClaw 等放 `~/.zshrc.local`。
- 新建 `~/.zshrc.local` 时，安装器会自动检测 `~/.nvm/nvm.sh` 并启用 nvm，
  安装后新终端可直接使用 nvm 管理的 `node`/`claude`；已有文件保持不动，只有
  与当前模板逐字节一致时才会先备份再自动补全可检测项。
- 安装器会检测本机代理监听端口并填入注释模板，但不会自动开启代理；需要时
  再取消注释。端口必须与 Clash/Mihomo 实际监听一致（本机常见 `7897`，
  ClashX 常见 `7890`）；端口写错会导致终端网络完全不通。
- Ubuntu 需要手动 `chsh -s "$(command -v zsh)"`；安装器不会自动改登录 shell。
- 详细说明：`shell/README.md`。

### 10.3 主题与终端 profile

- Starship 使用 Catppuccin Mocha Powerline；tmux 使用同色系状态栏。
- 终端 profile 在 `shell/terminal/`，安装器复制到
  `${XDG_DATA_HOME:-$HOME/.local/share}/dev_env/terminal/`，但不自动修改终端偏好。
  Ghostty 例外：其纯文本配置由安装器链接到 `~/.config/ghostty/config`。
- 导入方式：`shell/terminal/README.md`。
- Nerd Font：MesloLGSNerdFont Regular/Bold/Italic/BoldItalic；macOS 安装到
  `~/Library/Fonts`，Ubuntu 安装到 `~/.local/share/fonts`。

## 11. 相关文档

- 测试方法：[`TESTING.md`](./TESTING.md)
- 剪贴板与终端支持：[`CLIPBOARD.md`](./CLIPBOARD.md)
- Neovim 配置：[`../nvim/README.md`](../nvim/README.md)
- tmux 配置：[`../tmux/README.md`](../tmux/README.md)
- shell 配置：[`../shell/README.md`](../shell/README.md)
- 终端配色：[`../shell/terminal/README.md`](../shell/terminal/README.md)
- Nerd Font：[`../shell/fonts/README.md`](../shell/fonts/README.md)
- 平台脚本约定：[`../platforms/README.md`](../platforms/README.md)
- Ubuntu 离线包：[`../platforms/linux/ubuntu/24.04/offline/README.md`](../platforms/linux/ubuntu/24.04/offline/README.md)
- macOS 离线包：[`../platforms/macos/offline/README.md`](../platforms/macos/offline/README.md)
