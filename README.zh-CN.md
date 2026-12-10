# Larp AMD 4.6.1 + XeMFG 4× 部署指南

[English](https://github.com/yangsongrui/larp-xemfg-amd-setup/blob/main/README.md) · **简体中文**

在 Windows 上给现有的 Larp AMD 4.6.1 建立一套独立的 XeMFG 测试环境。启动入口固定使用 **Xbox Series X 档、3840×2160 输出、FSR Performance 超分、XeMFG 4×**。原安装继续从原启动器启动。这个组合在 **Radeon RX 7900 XTX** 上跑通过，其他 RX 7000 型号待验证。

## 安装

1. 从 [larp-amd 4.6.1 发布页](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.6.1) 解压原版。已有 **amd-4.6.1（42f2cf5）** 可直接使用。用它的配置程序指向你有权使用的本地游戏文件夹。
2. 从本仓库的 **Code → Download ZIP** 取得脚本并解压。退出原版 Larp，再从解压后的目录运行以下 PowerShell 命令。把示例路径换成你的 Larp 安装目录。

```powershell
.\Install-XeMFG.ps1 -LarpDirectory 'D:\Games\Larp-AMD-4.6.1' -DesktopShortcut
```

3. 双击桌面上新建的 *Larp-AMD-4.6.1-XeMFG* 快捷方式，或运行副本里的 **Play-XeMFG-4K.cmd**。等待管线缓存加载完，再继续到游戏。

默认在原安装旁边创建带有 `-XeMFG` 后缀的新文件夹。用 `-Destination` 可以指定另一个尚不存在的目录。脚本复制存档、设置和缓存，保留画质设置中与此预设无关的项目。需要从头生成缓存时可加 `-SkipCache`。使用 `-DesktopShortcut` 时，快捷方式指向新副本并设置相应的工作目录。

安装脚本会从上游发布页下载两个固定版本，并检查 SHA-256。若已下载，可把这两个归档以原文件名放在同一个目录，再用 `-ArchiveDirectory 'D:\Downloads'`。

| 依赖 | 此预设使用的版本 |
| --- | --- |
| [larp-amd](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.6.1) | `amd-4.6.1`，`42f2cf5` |
| [OptiScaler](https://github.com/optiscaler/OptiScaler-nightly/releases/tag/nightly-20261208) | `OptiScaler_v10.0.0-pre1_20261208_a50c3d8b.7z` |
| [MFG Unlocker](https://github.com/dashdogy/MFG-Unlocker/releases/tag/v1.7.3) | `MFGUnlocker-v1.7.3.zip` |

## 检查是否生效

原版 Larp 仍负责渲染并使用 FSR 超分。OptiScaler 读取超分链路的输入，把插帧交给 XeFG。MFG Unlocker 扩展 XeFG 的倍率。[OptiScaler.ini](OptiScaler.ini) 里的 `InterpolationCount = 3` 请求每张原始画面补三张。使用这套预设时，保持 Larp 自带的插帧关闭。

- `logs\play.log` 确认输出尺寸，`logs\system.log` 确认 Series X 档。
- `bin\OptiScaler.log` 中 `XeFG_Dx12::Activate SetEnabled: true` 表示 XeFG 已启用。在实际游戏场景里，`bin\RTXMFG-larp-*.log` 的 `"outputs":4` 表示对应批次请求了四张输出。用 PresentMon 的显示事件核对有多少画面真正送到显示器。
- 菜单、过场和载入时可能看到插帧停用或重启。用可操作场景检查实际帧率和卡顿。诊断时建议先保持驱动插帧关闭，便于识别是哪一层在生成画面。
- 打包后首次启动可能需要加载或编译管线。如果游戏停在本地 Player 入口，等进度完成后再用游戏显示的确认键或手柄 A。

## 7900 XTX 实测

### 玩家实玩反馈

| 项目 | 玩家实玩记录 |
| --- | --- |
| 原始渲染帧率 | 大致稳定在 **30 FPS** 左右 |
| XeMFG 插帧后帧率 | AMD 驱动面板显示约 **120 FPS** |
| 显存占用 | 约 **18.8 GB** |
| 卡顿 | 加载新场景时会卡顿约 **0.5 秒**，进入街道时也会出现卡顿。 |
| 画面表现 | 整体良好。按玩家观感，重影比游戏内置插帧和 AMD Fluid Motion Frames（AFMF）更轻。 |
| 手柄体验 | 整体良好 |

<details>
<summary>查看此前的 PresentMon 采样</summary>

| 测试项目 | 记录结果 |
| --- | --- |
| 显卡与驱动版本 | RX 7900 XTX，`32.0.32015.7029` |
| 场景 | 开放世界的海边住宅区，走动和转镜头，约 80 秒 |
| 画面设置 | Xbox Series X 档，3840×2160 输出，无边框全屏，FSR 性能档 |
| 平均原始渲染帧率 | **24.4 FPS**，来自 Larp 每秒一次的帧率采样 |
| 平均实际显示帧率 | **89.9 FPS**，来自 PresentMon 2.6.1 的显示事件 |
| 显示帧间隔 | 第 99 百分位为 **32.0 ms**，最长一次约 **1.42 秒**。 |

统计取录像的第 11 至第 91 秒，跳过开头的地图画面。这段有 79 次原始帧率采样和 7,196 条显示记录。显示帧率按首尾显示事件的时间差计算。实测显示帧率约为原始渲染帧率的 **3.69 倍**。这次跑通了 4× 模式，长时间稳定性仍待验证。测试选用 FSR 性能档，并核实了输出分辨率。

</details>

### 测试机配置

| 硬件或系统 | 配置 |
| --- | --- |
| 处理器 | Intel Raptor Lake-S，24 核（8 个性能核 + 16 个能效核）、32 线程 |
| 显卡 | AMD Radeon RX 7900 XTX，24 GB GDDR6 |
| 显卡驱动 | 32.0.32015.7029 |
| 内存 | 32 GB DDR4-4000（2 × 16 GB） |
| 游戏和着色器缓存所在硬盘 | SATA SSD |
| 显示器 | 3840×2160，160 Hz |
| 操作系统 | Windows 11 专业版，内部版本 26300 |

## 恢复与卸载

回到原来的桌面快捷方式即可继续原安装。测试进度保存在副本的 `data` 目录。需要留下测试进度时，删除副本前先单独备份该目录。卸载此组合时退出游戏，再移除新建的副本和对应快捷方式。

本仓库提供部署脚本、配置和测试摘要。游戏文件和运行时依赖由用户从拥有授权的来源取得。上游许可分别见 [larp-amd GPL-3.0-or-later](https://github.com/iceboerg00/larp-amd/blob/amd-4.6.1/LICENSE)、[OptiScaler GPL-3.0](https://github.com/optiscaler/OptiScaler/blob/a50c3d8b/LICENSE)、[MFG Unlocker MIT](https://github.com/dashdogy/MFG-Unlocker/blob/v1.7.3/LICENSE)。本仓库的脚本和配置按 [GPL-3.0](LICENSE) 发布。XeMFG 的接入方式参见 [MFG Unlocker 文档](https://github.com/dashdogy/MFG-Unlocker/blob/v1.7.3/docs/xemfg.md#xemfg-with-optiscaler)。
