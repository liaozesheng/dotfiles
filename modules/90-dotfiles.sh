# shellcheck shell=bash
module_name="dotfiles"
module_description="应用 dotfiles（chezmoi，可选）"

module_run() {
  if ! is_enabled "${ENABLE_DOTFILES:-0}"; then
    log "dotfiles 模块已禁用（ENABLE_DOTFILES=0）"
    return 0
  fi

  if have chezmoi; then
    log "使用 chezmoi apply 应用 dotfiles"
    run chezmoi apply
  else
    warn "未安装 chezmoi，跳过 dotfiles 应用"
  fi
}
