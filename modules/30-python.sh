# shellcheck shell=bash
module_name="python"
module_description="pip / poetry / pdm / uv 换源"

module_run() {
  if ! is_enabled "${ENABLE_PYTHON:-1}"; then
    log "python 模块已禁用（ENABLE_PYTHON=0）"
    return 0
  fi

  # chsrc 的 python target 会同时处理 pip、poetry、pdm、uv
  if have "$CHSRC_BIN"; then
    if ! run "$CHSRC_BIN" set python; then
      warn "chsrc set python 失败"
    fi
  else
    warn "未找到 chsrc，跳过 pip/uv 换源"
  fi

  if [[ -n "${UV_DEFAULT_INDEX:-}" ]]; then
    ensure_env_line "UV_DEFAULT_INDEX" "$UV_DEFAULT_INDEX"
  fi
  if [[ -n "${UV_PYTHON_INSTALL_MIRROR:-}" ]]; then
    ensure_env_line "UV_PYTHON_INSTALL_MIRROR" "$UV_PYTHON_INSTALL_MIRROR"
  fi
}
