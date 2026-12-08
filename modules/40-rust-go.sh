# shellcheck shell=bash
module_name="rust-go"
module_description="Rust / rustup / Go 换源"

module_run() {
  if ! is_enabled "${ENABLE_RUST_GO:-1}"; then
    log "rust-go 模块已禁用（ENABLE_RUST_GO=0）"
    return 0
  fi

  if ! have "$CHSRC_BIN"; then
    warn "未找到 chsrc，跳过 Rust/Go 换源"
    return 0
  fi

  if ! run "$CHSRC_BIN" set rust; then
    warn "chsrc set rust 失败"
  fi
  if ! run "$CHSRC_BIN" set rustup; then
    warn "chsrc set rustup 失败（可能当前 chsrc 版本不支持）"
  fi
  if ! run "$CHSRC_BIN" set go; then
    warn "chsrc set go 失败"
  fi
}
