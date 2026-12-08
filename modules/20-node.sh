# shellcheck shell=bash
module_name="node"
module_description="npm / yarn / pnpm 与 Node 二进制下载镜像"

module_run() {
  if ! is_enabled "${ENABLE_NODE:-1}"; then
    log "node 模块已禁用（ENABLE_NODE=0）"
    return 0
  fi

  if have "$CHSRC_BIN"; then
    if ! run "$CHSRC_BIN" set node; then
      warn "chsrc set node 失败"
    fi
    if ! run "$CHSRC_BIN" set nvm; then
      warn "chsrc set nvm 失败（可能未安装 nvm，稍后仍会写入环境变量）"
    fi
  else
    warn "未找到 chsrc，跳过 npm/yarn/pnpm 换源"
  fi

  # 给 nvm / fnm 的 Node 二进制下载使用国内镜像
  ensure_env_line "NVM_NODEJS_ORG_MIRROR" "$NODE_MIRROR"
  ensure_env_line "FNM_NODE_DIST_MIRROR" "$NODE_MIRROR"
}
