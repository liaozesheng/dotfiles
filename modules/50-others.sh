# shellcheck shell=bash
module_name="others"
module_description="conda / Homebrew / Flathub 等可选换源"

module_run() {
  if ! is_enabled "${ENABLE_OTHERS:-0}"; then
    log "others 模块已禁用（ENABLE_OTHERS=0）"
    return 0
  fi

  if ! have "$CHSRC_BIN"; then
    warn "未找到 chsrc，跳过可选换源"
    return 0
  fi

  if [[ "${ENABLE_CONDA:-0}" == "1" ]]; then
    run "$CHSRC_BIN" set conda || warn "chsrc set conda 失败"
  fi
  if [[ "${ENABLE_BREW:-0}" == "1" ]]; then
    run "$CHSRC_BIN" set brew || warn "chsrc set brew 失败"
  fi
  if [[ "${ENABLE_FLATHUB:-0}" == "1" ]]; then
    run "$CHSRC_BIN" set flathub || warn "chsrc set flathub 失败"
  fi
}
