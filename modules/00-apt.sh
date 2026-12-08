# shellcheck shell=bash
module_name="apt"
module_description="配置 Ubuntu apt 软件源（chsrc 优先，LinuxMirrors 回退）"

module_run() {
  if ! is_enabled "${ENABLE_APT:-1}"; then
    log "apt 模块已禁用（ENABLE_APT=0）"
    return 0
  fi

  if have "$CHSRC_BIN"; then
    log "使用 chsrc 切换 Ubuntu apt 源"
    run_sudo "$CHSRC_BIN" set ubuntu
    return 0
  fi

  warn "未找到 chsrc，回退到 LinuxMirrors main.sh"
  run_remote_script "$LINUXMIRRORS_MAIN_URL"

  if [[ "$DRY_RUN" == "1" ]]; then
    log "dry-run：实际运行时会尝试安装 chsrc"
  elif ensure_chsrc; then
    log "chsrc 已就绪，后续模块可以继续使用"
  else
    warn "chsrc 不可用；依赖 chsrc 的模块将跳过"
  fi
}
