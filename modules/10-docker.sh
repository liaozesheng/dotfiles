# shellcheck shell=bash
module_name="docker"
module_description="Docker Hub 换源 / 可选的 Docker 安装与镜像加速"

module_run() {
  if ! is_enabled "${ENABLE_DOCKER:-1}"; then
    log "docker 模块已禁用（ENABLE_DOCKER=0）"
    return 0
  fi

  if have "$CHSRC_BIN"; then
    if ! run_sudo "$CHSRC_BIN" set dockerhub; then
      warn "chsrc 设置 Docker Hub 镜像失败，继续尝试 LinuxMirrors"
    fi
  else
    warn "未找到 chsrc，跳过 Docker Hub 源设置"
  fi

  if [[ "${DOCKER_INSTALL:-0}" == "1" ]]; then
    log "调用 LinuxMirrors 安装 Docker 并配置镜像"
    run_remote_script "$LINUXMIRRORS_DOCKER_URL"
    return 0
  fi

  if [[ "${DOCKER_REGISTRY_MIRROR:-1}" == "1" ]]; then
    if have docker; then
      log "Docker 已安装，仅配置镜像加速器"
      run_remote_script "$LINUXMIRRORS_DOCKER_URL" --only-registry
    else
      log "Docker 未安装且 DOCKER_INSTALL=0，跳过"
    fi
  fi
}
