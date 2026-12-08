#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=0
ASSUME_YES=0
ONLY=""
SUDO=""
BACKUP_DIR=""
OS_VERSION=""
ARCH="$(uname -m)"

# shellcheck source=lib/common.sh
source "$ROOT_DIR/lib/common.sh"
setup_colors

if [[ -f "$ROOT_DIR/config/mirrors.conf" ]]; then
  # shellcheck source=config/mirrors.conf
  source "$ROOT_DIR/config/mirrors.conf"
fi

usage() {
  cat <<'EOF'
Ubuntu 初始化脚本（骨架）

用法：
  ./init.sh [选项]

选项：
  --dry-run          只打印将执行的命令，不修改系统
  --yes, -y          跳过交互确认
  --only <模块>      只运行指定模块，逗号分隔，例如：--only apt,node
  --list             列出模块
  -h, --help         显示帮助

模块开关与镜像配置见 config/mirrors.conf。
EOF
}

list_modules() {
  local file
  for file in "$ROOT_DIR"/modules/*.sh; do
    [[ -e "$file" ]] || continue
    module_name=""
    module_description=""
    # shellcheck disable=SC1090
    source "$file"
    printf '%-12s %s\n' "${module_name:-?}" "${module_description:-}"
  done
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      --yes|-y)
        ASSUME_YES=1
        shift
        ;;
      --only)
        [[ $# -ge 2 ]] || die "--only 需要一个参数"
        ONLY="$2"
        shift 2
        ;;
      --only=*)
        ONLY="${1#*=}"
        shift
        ;;
      --list)
        list_modules
        exit 0
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        die "未知参数：$1（使用 --help 查看用法）"
        ;;
    esac
  done
}

detect_os() {
  local os_release="${UBUNTU_INIT_OS_RELEASE:-/etc/os-release}"
  [[ -r "$os_release" ]] || die "无法读取 $os_release，当前脚本仅支持 Ubuntu"
  # shellcheck disable=SC1090,SC1091
  . "$os_release"
  [[ "${ID:-}" == "ubuntu" ]] || die "当前仅支持 Ubuntu；检测到 ID=${ID:-unknown}"
  OS_VERSION="${VERSION_ID:-unknown}"
  ARCH="$(uname -m)"
  log "系统：Ubuntu ${OS_VERSION} (${ARCH})"
  case "$OS_VERSION" in
    22.04|24.04|26.04) ;;
    *) warn "未在 Ubuntu ${OS_VERSION} 上验证过，继续但请谨慎" ;;
  esac
}

detect_sudo() {
  if [[ "${EUID}" -eq 0 ]]; then
    SUDO=""
  elif have sudo; then
    SUDO="sudo"
  else
    die "需要 root 或 sudo"
  fi
}

setup_backup() {
  local state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/ubuntu-init/backups"
  if [[ "$DRY_RUN" == "1" ]]; then
    BACKUP_DIR="$state_dir/dry-run"
    log "备份目录（dry-run 不创建）：$BACKUP_DIR"
    return 0
  fi
  BACKUP_DIR="$state_dir/$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$BACKUP_DIR"
  log "备份目录：$BACKUP_DIR"
}

run_modules() {
  local file
  local failures=()
  for file in "$ROOT_DIR"/modules/*.sh; do
    [[ -e "$file" ]] || continue
    module_name=""
    module_description=""
    # shellcheck disable=SC1090
    source "$file"
    if [[ -z "$module_name" ]]; then
      warn "模块缺少 module_name：$file"
      continue
    fi
    if ! declare -F module_run >/dev/null 2>&1; then
      warn "模块缺少 module_run：$file"
      continue
    fi
    module_selected "$module_name" || continue
    log "==> [$module_name] ${module_description:-}"
    if ! ( set -e; module_run ); then
      warn "模块失败：$module_name"
      failures+=("$module_name")
    fi
  done
  if ((${#failures[@]} > 0)); then
    error "以下模块失败：${failures[*]}"
    exit 1
  fi
}

main() {
  parse_args "$@"
  detect_os
  detect_sudo
  setup_backup
  log "镜像偏好：${MIRROR_PREFERENCE:-auto}；dry-run=${DRY_RUN}；yes=${ASSUME_YES}"
  if [[ "$DRY_RUN" != "1" && "$ASSUME_YES" != "1" ]]; then
    if ! confirm "即将修改系统软件源和用户环境，继续？"; then
      log "已取消"
      exit 0
    fi
    ASSUME_YES=1
  fi
  run_modules
  log "完成。备份目录：$BACKUP_DIR"
}

main "$@"
