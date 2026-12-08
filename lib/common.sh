#!/usr/bin/env bash
# shellcheck shell=bash
# Shared helpers for init.sh. This file is sourced, not executed directly.

: "${DRY_RUN:=0}"
: "${ASSUME_YES:=0}"
: "${ONLY:=}"
: "${SUDO:=}"
: "${BACKUP_DIR:=}"
: "${CHSRC_BIN:=chsrc}"

setup_colors() {
  if [[ -t 1 ]]; then
    COLOR_RESET=$'\033[0m'
    COLOR_BLUE=$'\033[34m'
    COLOR_GREEN=$'\033[32m'
    COLOR_YELLOW=$'\033[33m'
    COLOR_RED=$'\033[31m'
    COLOR_MAGENTA=$'\033[35m'
  else
    COLOR_RESET=""
    COLOR_BLUE=""
    COLOR_GREEN=""
    COLOR_YELLOW=""
    COLOR_RED=""
    COLOR_MAGENTA=""
  fi
}

log() {
  printf '%s[%s]%s %s\n' "${COLOR_BLUE:-}" "$(date +%H:%M:%S)" "${COLOR_RESET:-}" "$*"
}

warn() {
  printf '%s[WARN]%s %s\n' "${COLOR_YELLOW:-}" "${COLOR_RESET:-}" "$*" >&2
}

error() {
  printf '%s[ERROR]%s %s\n' "${COLOR_RED:-}" "${COLOR_RESET:-}" "$*" >&2
}

die() {
  error "$*"
  exit 1
}

have() {
  command -v "$1" >/dev/null 2>&1
}

run() {
  if [[ "$DRY_RUN" == "1" ]]; then
    printf '%s[dry-run]%s %s\n' "${COLOR_MAGENTA:-}" "${COLOR_RESET:-}" "$(printf '%q ' "$@")"
    return 0
  fi
  "$@"
}

run_sudo() {
  if [[ "$DRY_RUN" == "1" ]]; then
    printf '%s[dry-run]%s sudo %s\n' "${COLOR_MAGENTA:-}" "${COLOR_RESET:-}" "$(printf '%q ' "$@")"
    return 0
  fi
  if [[ -n "${SUDO:-}" ]]; then
    "$SUDO" "$@"
  else
    "$@"
  fi
}

confirm() {
  local prompt="$1"
  local reply
  if [[ "$ASSUME_YES" == "1" ]]; then
    return 0
  fi
  if [[ ! -t 0 ]]; then
    warn "非交互环境且未指定 --yes，跳过：$prompt"
    return 1
  fi
  read -r -p "$prompt [y/N] " reply
  [[ "$reply" =~ ^[Yy]$ ]]
}

require_cmd() {
  have "$1" || die "缺少命令：$1"
}

backup_file() {
  local path="$1"
  local target
  [[ -e "$path" ]] || return 0
  [[ -n "${BACKUP_DIR:-}" ]] || return 0
  if [[ "$DRY_RUN" == "1" ]]; then
    log "[dry-run] 备份 $path -> $BACKUP_DIR"
    return 0
  fi
  mkdir -p "$BACKUP_DIR"
  target="$BACKUP_DIR/$(printf '%s' "$path" | sed 's#^/##; s#/#__#g')"
  cp -a "$path" "$target"
}

ensure_env_line() {
  local key="$1"
  local value="$2"
  local env_dir="${XDG_CONFIG_HOME:-$HOME/.config}/ubuntu-init"
  local env_file="$env_dir/env.sh"
  local line
  local source_line
  local rc

  line="$(printf 'export %s=%q' "$key" "$value")"

  if [[ "$DRY_RUN" == "1" ]]; then
    log "[dry-run] 写入 $env_file：$line"
    log "[dry-run] 确保 ~/.bashrc（以及存在的 ~/.zshrc）加载 $env_file"
    return 0
  fi

  mkdir -p "$env_dir"
  if [[ -f "$env_file" ]]; then
    backup_file "$env_file"
  fi
  touch "$env_file"
  grep -v -E "^export ${key}=" "$env_file" > "$env_file.tmp" || true
  mv "$env_file.tmp" "$env_file"
  printf '%s\n' "$line" >> "$env_file"

  source_line="[ -f \"$env_file\" ] && . \"$env_file\""
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [[ "$rc" == "$HOME/.zshrc" && ! -e "$rc" ]]; then
      continue
    fi
    touch "$rc"
    if ! grep -Fq "$source_line" "$rc"; then
      backup_file "$rc"
      printf '\n%s\n' "$source_line" >> "$rc"
    fi
  done
}

run_remote_script() {
  local url="$1"
  local rc=0
  local tmp
  shift
  if [[ "$DRY_RUN" == "1" ]]; then
    log "[dry-run] 下载并执行 $url $*"
    return 0
  fi
  confirm "即将下载并执行远程脚本：$url，继续？" || {
    warn "已跳过 $url"
    return 0
  }
  require_cmd curl
  tmp="$(mktemp)" || die "mktemp 失败"
  if ! curl -fsSL "$url" -o "$tmp"; then
    rm -f "$tmp"
    die "下载失败：$url"
  fi
  bash "$tmp" "$@" || rc=$?
  rm -f "$tmp"
  return "$rc"
}

ensure_chsrc() {
  local arch
  local url
  local tmp
  have "$CHSRC_BIN" && return 0
  if [[ "$DRY_RUN" == "1" ]]; then
    log "[dry-run] 实际运行时会尝试安装 chsrc"
    return 0
  fi
  if [[ "${CHSRC_AUTO_INSTALL:-1}" != "1" ]]; then
    warn "未找到 $CHSRC_BIN，且 CHSRC_AUTO_INSTALL=0"
    return 1
  fi
  case "$(uname -m)" in
    x86_64|amd64) arch="amd64" ;;
    aarch64|arm64) arch="arm64" ;;
    *)
      warn "chsrc 自动安装暂不支持架构：$(uname -m)"
      return 1
      ;;
  esac
  url="https://gitee.com/RubyMetric/chsrc/releases/download/pre/chsrc_latest-1_${arch}.deb"
  tmp="$(mktemp --suffix=.deb)" || return 1
  log "尝试安装 chsrc：$url"
  if ! run curl -fsSL "$url" -o "$tmp"; then
    rm -f "$tmp"
    warn "chsrc 下载失败，请手动安装：https://chsrc.run/"
    return 1
  fi
  if ! run_sudo apt install -y "$tmp"; then
    run_sudo dpkg -i "$tmp" || true
  fi
  rm -f "$tmp"
  have "$CHSRC_BIN"
}

is_enabled() {
  [[ "${1:-0}" == "1" ]]
}

module_selected() {
  local name="$1"
  local item
  local items=()
  [[ -z "${ONLY:-}" ]] && return 0
  IFS=',' read -r -a items <<< "$ONLY"
  for item in "${items[@]}"; do
    item="${item// /}"
    [[ "$item" == "$name" ]] && return 0
  done
  return 1
}
