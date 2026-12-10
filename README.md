# Larp AMD 4.6.1 + XeMFG 4× Setup

**English** · [简体中文](https://github.com/yangsongrui/larp-xemfg-amd-setup/blob/main/README.zh-CN.md)

Set up XeMFG in a separate copy of your Larp AMD 4.6.1 installation on Windows. The included launcher uses the **Xbox Series X profile, 3840×2160 output, FSR Performance upscaling, and XeMFG 4×**. Keep using your original launcher to play with your existing setup. This combination ran on a **Radeon RX 7900 XTX**. Other RX 7000 models are unverified.

## Install

1. Extract the stock package from the [larp-amd 4.6.1 release](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.6.1), or use your existing `amd-4.6.1` installation (commit `42f2cf5`). Use the stock configuration tool to point Larp at local game files you are authorized to use.
2. Select **Code → Download ZIP** on this repository and extract the scripts. Close the original Larp instance, then run the following PowerShell command from the extracted directory. Replace the example path with your Larp installation path.

```powershell
.\Install-XeMFG.ps1 -LarpDirectory 'D:\Games\Larp-AMD-4.6.1' -DesktopShortcut
```

3. Open the new *Larp-AMD-4.6.1-XeMFG* desktop shortcut or run **Play-XeMFG-4K.cmd** in the new directory. Wait for the pipeline cache to finish loading before entering the game.

By default, the installer creates a sibling directory with an `-XeMFG` suffix. Use `-Destination` to choose a different path that does not exist yet. The installer copies saves, settings, and cache files and preserves graphics settings outside the preset. Use `-SkipCache` to start with a fresh cache. The `-DesktopShortcut` switch creates a shortcut with the new copy as its working directory.

The installer downloads two pinned archives from their upstream releases and checks their SHA-256 hashes. If you already have both archives, keep their original filenames in the same folder and pass `-ArchiveDirectory 'D:\Downloads'`.

| Dependency | Version used by this preset |
| --- | --- |
| [larp-amd](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.6.1) | `amd-4.6.1`, commit `42f2cf5` |
| [OptiScaler](https://github.com/optiscaler/OptiScaler-nightly/releases/tag/nightly-20261208) | `OptiScaler_v10.0.0-pre1_20261208_a50c3d8b.7z` |
| [MFG Unlocker](https://github.com/dashdogy/MFG-Unlocker/releases/tag/v1.7.3) | `MFGUnlocker-v1.7.3.zip` |

## Verify frame generation

Larp renders the game and applies FSR upscaling. OptiScaler takes the upscaler inputs and passes them to XeFG for frame generation. MFG Unlocker extends the available XeFG multipliers. The preset sets `InterpolationCount = 3` to request three generated frames per rendered frame. Keep Larp's built-in frame generation off with this preset. [OptiScaler.ini](https://github.com/yangsongrui/larp-xemfg-amd-setup/blob/main/OptiScaler.ini)

- Check `logs\play.log` for the output resolution and `logs\system.log` for the Xbox Series X profile.
- In `bin\OptiScaler.log`, `XeFG_Dx12::Activate SetEnabled: true` confirms that XeFG is enabled. During gameplay, `"outputs":4` in `bin\RTXMFG-larp-*.log` means a batch requested four output frames. Use PresentMon display events to measure how many frames reached the display.
- Frame generation can pause or restart in menus, cutscenes, and loading screens. Check frame rate and stutters during active gameplay. When diagnosing which layer is generating frames, keep driver-level frame generation off.
- The first launch may need to load or compile pipelines. If the game waits at the local Player prompt, let that finish, then use the confirmation key shown on screen or press A on a controller.

## RX 7900 XTX benchmark

### Follow-up playtest

| Metric | Player-reported result |
| --- | --- |
| Rendered frame rate | About **30 FPS**, generally steady |
| Frame rate with XeMFG | About **120 FPS** on the AMD Software performance overlay |
| Video memory usage | About **18.8 GB** |
| Stutter | About **0.5 seconds** when loading a new area. Stutters also occurred when entering streets. |
| Image quality | Good overall. The player saw less ghosting than with in-game frame generation or AMD Fluid Motion Frames (AFMF). |
| Controller experience | Good overall |

<details>
<summary>Earlier test measured with PresentMon</summary>

| Metric | Recorded result |
| --- | --- |
| Graphics card and driver | RX 7900 XTX, `32.0.32015.7029` |
| Route | About 80 seconds of movement and camera turns in an open-world waterfront residential area |
| Graphics settings | Xbox Series X profile, 3840×2160 output, borderless fullscreen, FSR Performance |
| Rendered frame rate | **24.4 FPS** on average, from Larp's one-second samples |
| Displayed frame rate | **89.9 FPS**, from PresentMon 2.6.1 display events |
| Time between displayed frames | **32.0 ms** at the 99th percentile. The longest gap was about **1.42 seconds**. |

The analysis uses seconds 11–91 of the recording, after the opening map view. The window contains 79 rendered-FPS samples and 7,196 display records. Displayed FPS uses the elapsed time between the first and last display events. The measured ratio was about **3.69×**. The 4× mode ran during this test, and long-session stability remains unverified. FSR Performance was selected, and the resolution check covered the output size.

</details>

### Test PC configuration

| Component | Configuration |
| --- | --- |
| CPU | Intel Raptor Lake-S, 24 cores (8 performance + 16 efficiency), 32 threads |
| Graphics card | AMD Radeon RX 7900 XTX, 24 GB GDDR6 |
| Graphics driver | 32.0.32015.7029 |
| Memory | 32 GB DDR4-4000 (2 × 16 GB) |
| Game and shader cache storage | SATA SSD |
| Display | 3840×2160 at 160 Hz |
| Operating system | Windows 11 Pro, build 26300 |

## Restore or uninstall

To return to your original setup, use the original desktop shortcut. Progress made in the XeMFG copy is stored in its `data` directory. Back up that directory before removing the copy if you want to keep that progress. To uninstall, exit the game and remove the new copy and its desktop shortcut.

This repository provides deployment scripts, configuration, and a benchmark summary. Obtain game files and runtime dependencies from sources you are authorized to use. This repository's scripts and configuration are provided under [GPL-3.0](LICENSE). The upstream licenses are [larp-amd GPL-3.0-or-later](https://github.com/iceboerg00/larp-amd/blob/amd-4.6.1/LICENSE), [OptiScaler GPL-3.0](https://github.com/optiscaler/OptiScaler/blob/a50c3d8b/LICENSE), and [MFG Unlocker MIT](https://github.com/dashdogy/MFG-Unlocker/blob/v1.7.3/LICENSE). The [MFG Unlocker documentation](https://github.com/dashdogy/MFG-Unlocker/blob/v1.7.3/docs/xemfg.md#xemfg-with-optiscaler) describes the XeMFG integration.
