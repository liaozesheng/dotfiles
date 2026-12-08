# Ubuntu Init（dotfiles）

Ubuntu 22.04 / 24.04 / 26.04 初始化脚本骨架，重点解决国内网络环境下的软件源问题。

不重复维护镜像清单，而是编排两个成熟项目：

- [chsrc](https://github.com/RubyMetric/chsrc)：全平台换源工具，支持 Ubuntu apt、npm/yarn/pnpm、pip/poetry/pdm/uv、rust/rustup、go、conda、dockerhub、brew、flathub 等。
- [LinuxMirrors](https://github.com/SuperManito/LinuxMirrors)：系统 apt 源与 Docker 安装/镜像加速脚本。

> 当前是 v0.1 骨架：默认只在 Ubuntu 上执行，支持 `--dry-run`；请先在虚拟机或容器里验证，再用于生产。项目尚未做完整的回滚和自动化测试。

## 快速开始

```bash
git clone https://github.com/liaozesheng/dotfiles.git
cd dotfiles

./init.sh --list          # 查看模块
./init.sh --dry-run       # 只打印将执行的命令
./init.sh                 # 交互确认后执行
./init.sh --yes --only apt,node,python
```

**不要用 `sudo ./init.sh` 跑整个脚本。** 以普通用户运行，脚本会在需要时调用 `sudo`；这样 npm/uv 等用户级配置才会写到当前用户的家目录。

## 模块

| 模块 | 作用 | 依赖 |
|---|---|---|
| `apt` | Ubuntu apt 源；优先 `chsrc set ubuntu`，回退 LinuxMirrors `main.sh` | chsrc 或 curl |
| `docker` | Docker Hub 换源；可选安装 Docker / 镜像加速 | chsrc、LinuxMirrors、可选 Docker |
| `node` | `chsrc set node`（npm/yarn/pnpm）、`chsrc set nvm`、nvm/fnm 的 Node 二进制镜像 | chsrc |
| `python` | `chsrc set python`（pip/poetry/pdm/uv），写入 uv 索引镜像 | chsrc |
| `rust-go` | `chsrc set rust`、`set rustup`、`set go` | chsrc |
| `others` | conda / brew / flathub 等可选换源 | chsrc，默认关闭 |
| `dotfiles` | `chezmoi apply`，默认关闭 | chezmoi |

## 配置

编辑 `config/mirrors.conf`：

- `ENABLE_*`：模块开关；`--only` 可进一步限制本次运行。
- `MIRROR_PREFERENCE`：仅作记录；chsrc 默认自动测速选源。
- `CHSRC_AUTO_INSTALL=1`：chsrc 缺失时，从 Gitee 下载 `.deb` 并尝试安装（amd64/arm64）。
- `LINUXMIRRORS_MAIN_URL` / `LINUXMIRRORS_DOCKER_URL`：LinuxMirrors 回退脚本。
- `DOCKER_INSTALL=0`：默认不改动 Docker 安装，仅在已安装时配置镜像加速。
- `NODE_MIRROR`：nvm/fnm 的 Node 二进制下载镜像。
- `UV_DEFAULT_INDEX`：uv 默认包索引；`UV_PYTHON_INSTALL_MIRROR` 按 uv 当前文档填写。

## 用户环境文件与备份

- 模块写入 `~/.config/ubuntu-init/env.sh`，并在 `~/.bashrc`（以及已存在的 `~/.zshrc`）中追加加载行：
  - `NVM_NODEJS_ORG_MIRROR`、`FNM_NODE_DIST_MIRROR`
  - `UV_DEFAULT_INDEX`、`UV_PYTHON_INSTALL_MIRROR`
- 每次运行备份到 `~/.local/state/ubuntu-init/backups/<时间戳>/`。
- apt 源、Docker 配置的备份由 chsrc / LinuxMirrors 自己负责；后续版本会增加统一的系统文件备份与回滚。

## 开发与测试

```bash
tests/shellcheck.sh          # 需要 shellcheck
tests/docker-dry-run.sh      # 需要 Docker，在 ubuntu:24.04 里跑 --list 和 --dry-run
```

骨架的验证目标：Ubuntu 22.04 / 24.04 / 26.04，amd64 / arm64。

## TODO

- [ ] 在 22.04 / 24.04 / 26.04 容器里跑通真实换源（而不只是 dry-run）
- [ ] 验证 chsrc arm64 `.deb` 资产名称
- [ ] Docker 安装的非交互参数与镜像源选择
- [ ] 统一备份与 `--rollback`（apt 源、`daemon.json`、`.npmrc`、`pip.conf`、`uv.toml`、cargo config）
- [ ] GitHub Actions：shellcheck + 容器矩阵
- [ ] 镜像健康检查与 fallback 顺序
- [ ] 许可证选择（当前未添加）

## 上游与许可

- chsrc：GPL-3.0-or-later + MIT，见 https://github.com/RubyMetric/chsrc
- LinuxMirrors：见 https://github.com/SuperManito/LinuxMirrors
- 本仓库目前只是编排脚本；如果复制上游代码，请遵循其许可证。
