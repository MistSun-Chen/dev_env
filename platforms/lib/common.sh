#!/usr/bin/env bash
# Shared helpers for dev_env platform installers.
# Source this file; do not execute it directly.

dev_env_log() {
  if declare -F log >/dev/null 2>&1; then
    log "$@"
  else
    printf '[dev_env] %s\n' "$*"
  fi
}

dev_env_warn() {
  if declare -F warn >/dev/null 2>&1; then
    warn "$@"
  else
    printf '[dev_env] %s\n' "$*" >&2
  fi
}

# Validate a tmux version before using it in a filesystem path.
# Accepts 3.8, 3.8a, 3.8.1, etc.; rejects slashes and "..".
dev_env_validate_tmux_version() {
  local version="$1"
  [[ "$version" =~ ^[0-9]+([.][0-9]+)*[a-z]?$ ]]
}

dev_env_validate_mermaid_ascii_version() {
  local version="$1"
  [[ "$version" =~ ^[0-9]+([.][0-9]+)*$ ]]
}

# Install a bundled mermaid-ascii tarball offline.
# dev_env_install_mermaid_ascii <bundle_dir> <version> <asset>
# The tarball contains a single executable named mermaid-ascii.
dev_env_install_mermaid_ascii() {
  local bundle_dir="$1"
  local version="$2"
  local asset="$3"
  local prefix="$HOME/.local/opt/mermaid-ascii-${version}"
  local local_bin="$HOME/.local/bin"

  dev_env_validate_mermaid_ascii_version "$version" || return 1
  [[ -n "$asset" && "$asset" != */* ]] || return 1
  [[ -f "$bundle_dir/$asset" ]] || return 1

  rm -rf "$prefix"
  install -d "$prefix" "$local_bin"
  tar -xzf "$bundle_dir/$asset" -C "$prefix"
  [[ -x "$prefix/mermaid-ascii" ]] || return 1
  chmod +x "$prefix/mermaid-ascii"
  ln -sfn "$prefix/mermaid-ascii" "$local_bin/mermaid-ascii"
  "$local_bin/mermaid-ascii" --help >/dev/null 2>&1
}

# Portable canonical path. macOS readlink(1) has no reliable -f.
dev_env_canonical_path() {
  # Avoid the name "path": in zsh it is tied to the PATH array and would
  # clobber command lookup if this file is ever sourced outside bash.
  local source_path="$1"
  local target

  if [[ -L "$source_path" ]]; then
    target="$(readlink "$source_path")"
    case "$target" in
      /*) source_path="$target" ;;
      *) source_path="$(dirname -- "$source_path")/$target" ;;
    esac
  fi

  if [[ -d "$source_path" ]]; then
    (cd -- "$source_path" && pwd -P)
  elif [[ -e "$source_path" ]]; then
    (cd -- "$(dirname -- "$source_path")" && printf '%s/%s\n' "$(pwd -P)" "$(basename -- "$source_path")")
  else
    printf '%s\n' "$source_path"
  fi
}

dev_env_backup_path() {
  local target_path="$1"
  local backup

  backup="${target_path}.bak.$(date +%Y%m%d-%H%M%S)"
  while [[ -e "$backup" || -L "$backup" ]]; do
    backup="${backup}-$$"
  done
  printf '%s\n' "$backup"
}

# dev_env_link_path <source> <destination> [label]
# Idempotent: skip when destination already points at source.
dev_env_link_path() {
  local src="$1"
  local dest="$2"
  local label="${3:-配置}"
  local src_real
  local dest_real
  local backup

  src_real="$(dev_env_canonical_path "$src")"

  if [[ -L "$dest" ]]; then
    dest_real="$(dev_env_canonical_path "$dest")"
    if [[ "$dest_real" == "$src_real" ]]; then
      dev_env_log "${label}已经链接到目标，跳过。"
      return 0
    fi
  fi

  if [[ -e "$dest" || -L "$dest" ]]; then
    backup="$(dev_env_backup_path "$dest")"
    mv "$dest" "$backup"
    dev_env_log "已备份旧${label}: $backup"
  fi

  install -d "$(dirname -- "$dest")"
  # Link to the resolved source: callers may pass a relative path, and a
  # relative symlink target would be interpreted relative to the destination.
  ln -sfn "$src_real" "$dest"
  dev_env_log "已链接${label}: $dest -> $src_real"
}

dev_env_deploy_nvim_config() {
  local src="$1"
  local xdg_config_home="${2:-${XDG_CONFIG_HOME:-$HOME/.config}}"

  dev_env_link_path "$src" "$xdg_config_home/nvim" "Neovim 配置"
}

dev_env_deploy_tmux_config() {
  local src="$1"
  local xdg_config_home="${2:-${XDG_CONFIG_HOME:-$HOME/.config}}"
  local dest="$xdg_config_home/tmux/tmux.conf"
  local legacy="$HOME/.tmux.conf"
  local backup

  # tmux may prefer ~/.tmux.conf over the XDG file; move it out of the way
  # (after backing it up) so there is only one active config.
  if [[ -e "$legacy" || -L "$legacy" ]]; then
    if [[ -L "$legacy" && "$(dev_env_canonical_path "$legacy")" == "$(dev_env_canonical_path "$src")" ]]; then
      :
    else
      backup="$(dev_env_backup_path "$legacy")"
      mv "$legacy" "$backup"
      dev_env_log "已备份旧的 ~/.tmux.conf: $backup"
    fi
  fi

  dev_env_link_path "$src" "$dest" "tmux 配置"
}

# Rewrite a file without changing its inode/permissions.
dev_env_rewrite_file() {
  local file="$1"
  local tmp

  tmp="$(mktemp "${file}.dev_env.XXXXXX")" || return 1
  if ! cat > "$tmp" || ! cat "$tmp" > "$file"; then
    rm -f "$tmp"
    return 1
  fi
  rm -f "$tmp"
}

# Replace every literal occurrence in a file.
dev_env_replace_literal() {
  local file="$1"
  local from="$2"
  local to="$3"
  local line

  {
    while IFS= read -r line || [[ -n "$line" ]]; do
      printf '%s\n' "${line//$from/$to}"
    done < "$file"
  } | dev_env_rewrite_file "$file"
}

# Turn an exact commented line ("# <line>") into an active line.
dev_env_uncomment_exact_line() {
  local file="$1"
  local line="$2"
  local current

  {
    while IFS= read -r current || [[ -n "$current" ]]; do
      if [[ "$current" == "# $line" ]]; then
        printf '%s\n' "$line"
      else
        printf '%s\n' "$current"
      fi
    done < "$file"
  } | dev_env_rewrite_file "$file"
}

# Return the first common local proxy port that is actually listening on
# 127.0.0.1 with a recognizable Clash/Mihomo process. Avoid treating an
# unrelated dev server on the same port as a proxy.
dev_env_detect_proxy_port() {
  local port
  local entries

  for port in 7897 7890; do
    if command -v lsof >/dev/null 2>&1; then
      entries="$(lsof -nP -iTCP:"$port" -sTCP:LISTEN -F cn 2>/dev/null || true)"
      if printf '%s\n' "$entries" | grep -Eiq '^c.*(mihomo|clash|verge)' \
        && printf '%s\n' "$entries" | grep -q "n127.0.0.1:${port}"; then
        printf '%s\n' "$port"
        return 0
      fi
    fi
    if command -v ss >/dev/null 2>&1; then
      entries="$(ss -lntp 2>/dev/null || true)"
      if printf '%s\n' "$entries" | grep -q "127.0.0.1:${port}" \
        && printf '%s\n' "$entries" | grep -Eiq 'mihomo|clash|verge'; then
        printf '%s\n' "$port"
        return 0
      fi
    fi
  done
  return 1
}

# Fill in the parts of a newly created ~/.zshrc.local that can be detected
# safely. Never enables a proxy: that changes network behavior, so the port
# is only filled into the commented example.
dev_env_autoconfigure_local() {
  local local_file="$1"
  # shellcheck disable=SC2016 # keep $HOME literal for the zsh config file
  local nvm_line='source "$HOME/.nvm/nvm.sh"'
  local proxy_port

  [[ -f "$local_file" ]] || return 0

  if [[ -f "$HOME/.nvm/nvm.sh" ]]; then
    if grep -qxF "$nvm_line" "$local_file"; then
      :
    elif grep -qxF "# $nvm_line" "$local_file"; then
      dev_env_uncomment_exact_line "$local_file" "$nvm_line" || return 1
      dev_env_log "检测到 nvm，已自动启用 ~/.nvm/nvm.sh。"
    else
      {
        printf '\n# dev_env: 检测到 nvm，自动启用\n'
        printf '%s\n' "$nvm_line"
      } >> "$local_file" || {
        dev_env_warn "无法写入 ${local_file}。"
        return 1
      }
      dev_env_log "检测到 nvm，已自动追加初始化。"
    fi
  fi

  proxy_port="$(dev_env_detect_proxy_port || true)"
  if [[ -n "$proxy_port" ]]; then
    dev_env_replace_literal "$local_file" "127.0.0.1:7897" "127.0.0.1:${proxy_port}" \
      || return 1
    dev_env_log "检测到本机代理监听 127.0.0.1:${proxy_port}；已更新模板端口（代理仍为注释，需要时再启用）。"
  fi
}

# Ghostty 的配置是纯文本，所以由 dev_env 直接管理；其他终端仍只提供
# 配色文件，需要在终端里手动导入。
dev_env_deploy_ghostty_config() {
  local shell_dir="$1"
  local xdg_config_home="${2:-${XDG_CONFIG_HOME:-$HOME/.config}}"
  local src="$shell_dir/terminal/ghostty/config"
  local theme_src="$shell_dir/terminal/ghostty/themes/Catppuccin Mocha"

  if [[ -f "$src" ]]; then
    dev_env_link_path "$src" "$xdg_config_home/ghostty/config" "Ghostty 配置"
  fi

  # Ghostty 的 macOS 包通常自带主题，但 Linux/GTK 构建不一定有；
  # 把主题文件也部署到用户配置目录，保证 theme = "Catppuccin Mocha" 可用。
  if [[ -f "$theme_src" ]]; then
    install -d "$xdg_config_home/ghostty/themes"
    install -m 644 "$theme_src" "$xdg_config_home/ghostty/themes/Catppuccin Mocha"
  fi
}

dev_env_deploy_shell_config() {
  local shell_dir="$1"
  local xdg_config_home="${2:-${XDG_CONFIG_HOME:-$HOME/.config}}"
  local local_file="$HOME/.zshrc.local"
  local example="$shell_dir/zshrc.local.example"
  local backup

  dev_env_link_path "$shell_dir/zshrc" "$HOME/.zshrc" "zsh 配置"
  dev_env_link_path "$shell_dir/starship.toml" "$xdg_config_home/starship.toml" "Starship 配置"
  dev_env_deploy_ghostty_config "$shell_dir" "$xdg_config_home"

  if [[ ! -e "$local_file" && ! -L "$local_file" ]]; then
    if [[ -f "$example" ]]; then
      install -m 600 "$example" "$local_file"
      if ! dev_env_autoconfigure_local "$local_file"; then
        dev_env_warn "${local_file} 自动补全失败；文件保留为模板。"
      fi
      dev_env_log "已创建 ${local_file}（chmod 600）；可检测项已自动配置，其余按需取消注释。"
    else
      dev_env_warn "缺少 ${example}，未创建 ~/.zshrc.local。"
    fi
  elif [[ -f "$local_file" && ! -L "$local_file" && -f "$example" ]] \
    && cmp -s "$local_file" "$example"; then
    # Only auto-fill a file that is byte-identical to the shipped template.
    # An arbitrary user-authored all-comments file must never be rewritten.
    backup="$(dev_env_backup_path "$local_file")"
    cp -p "$local_file" "$backup"
    if dev_env_autoconfigure_local "$local_file"; then
      dev_env_log "${local_file} 与模板一致，已备份到 ${backup} 并自动补全可检测项。"
    else
      dev_env_warn "${local_file} 自动补全失败；已保留备份 ${backup}。"
    fi
  else
    dev_env_log "$local_file 已存在，保持不动。"
  fi
}

# Install the vendored 2clip script as a user command. This is deliberately
# separate from dev_env_deploy_shell_config: 2clip is a tool, so it is still
# installed with --skip-config or --skip-shell.
dev_env_install_2clip() {
  local shell_dir="$1"
  local local_bin="${2:-$HOME/.local/bin}"
  local src="$shell_dir/vendor/2clip/2clip.sh"
  local dest="$local_bin/2clip"
  local backup

  [[ -f "$src" ]] || {
    dev_env_warn "找不到 2clip 脚本: $src"
    return 1
  }

  install -d "$local_bin"
  if [[ -f "$dest" && ! -L "$dest" ]] && ! cmp -s "$src" "$dest"; then
    backup="$(dev_env_backup_path "$dest")"
    cp -p "$dest" "$backup"
    dev_env_log "已备份旧 2clip: $backup"
  fi
  # Replace symlinks too: the installed command must keep working if the
  # offline bundle or repo checkout is later moved or deleted.
  rm -f "$dest"
  install -m 755 "$src" "$dest"
  dev_env_log "已安装 2clip: $dest"
}

dev_env_deploy_terminal_assets() {
  local shell_dir="$1"
  local data_home="${2:-${XDG_DATA_HOME:-$HOME/.local/share}}"
  local dst="$data_home/dev_env/terminal"

  if [[ -d "$shell_dir/terminal" ]]; then
    install -d "$dst"
    cp -a "$shell_dir/terminal/." "$dst/"
    dev_env_log "已复制终端配色资源: $dst"
  fi
}

# Offline bundles are often extracted under /tmp or ~/Downloads and deleted
# after installation. Copy their config trees to a stable data directory so
# ~/.zshrc and friends do not become dangling symlinks.
# Prints the destination directory; callers should log it themselves.
dev_env_stage_configs() {
  local bundle="$1"
  local data_home="${2:-${XDG_DATA_HOME:-$HOME/.local/share}}"
  local dst="$data_home/dev_env/config"
  local name

  [[ -d "$bundle/nvim" && -d "$bundle/tmux" && -d "$bundle/shell" ]] \
    || {
      dev_env_warn "离线包缺少 nvim/tmux/shell 配置目录: $bundle"
      return 1
    }

  install -d "$dst"
  for name in nvim tmux shell; do
    rm -rf "${dst:?}/$name"
    cp -a "$bundle/$name" "$dst/$name"
  done
  printf '%s\n' "$dst"
}
