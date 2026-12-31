<div align="center">
  <h1>🎧 Earmuff</h1>
  <p>守住耳边的安静。</p>
  <p><a href="https://github.com/Hezric/Earmuff/actions/workflows/ci.yml"><img src="https://github.com/Hezric/Earmuff/actions/workflows/ci.yml/badge.svg?branch=main" alt="持续集成"></a> <a href="https://github.com/Hezric/ScoopZephyr#install"><img src="https://img.shields.io/badge/Scoop-Zephyr-blue" alt="Scoop Zephyr"></a> <a href="https://github.com/Hezric/Earmuff/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT 许可"></a></p>
  <p><a href="README.md">English</a> · 中文</p>
</div>

<p align="center"><img src="docs/images/flyout.zh-CN.png" width="864" alt="Earmuff 浅色与深色浮窗"><br><sub>使用模拟设备的浏览器预览；Windows 中使用原生材质。</sub></p>

插上耳机、切换输出设备，或是系统重置之后，Windows 有时会毫无预兆地把音量弹回满格——那一瞬间的爆音足以震疼耳朵。Earmuff 静静守在系统托盘里，检测到音量突增就把它压下来。新设备默认受保护：音量跳到满格时降至 10%，其他高于 42% 的音量都会压回上限；每台设备也可单独开关。

| 能力 | Earmuff | Windows 音量合成器 | EarTrumpet / SoundSwitch |
| --- | :---: | :---: | :---: |
| 自动拦住突然飙到 100% 的爆音 | ✓ | ✗ | ✗ |
| 为受保护的设备统一设置音量上限 | ✓ | ✗ | ✗ |
| 新接入的输出设备默认开启保护 | ✓ | ✗ | ✗ |
| 定时暂停，到期自动恢复守护 | ✓ | ✗ | ✗ |

## 安装

在装有 WebView2 的 Windows 11 上，通过 [ScoopZephyr](https://github.com/Hezric/ScoopZephyr) 安装：

```powershell
scoop bucket add zephyr https://github.com/Hezric/ScoopZephyr
scoop install zephyr/earmuff
```

也可从[发布页](https://github.com/Hezric/Earmuff/releases/latest)下载 Windows x64 便携包，对照 `SHA256SUMS` 校验后解压。启动即启用保护。登录启动请另行管理；使用 Scoop 时指向 `current` 目录下的程序。

## 交给智能体

将下面的安装提示复制给你的智能体。

```text
从 https://github.com/Hezric/Earmuff/releases/latest 安装 Earmuff。
对照 SHA256SUMS 校验 Windows x64 便携包，解压并确认 earmuff.exe 存在；不要启动，
用 (Get-Item <earmuff.exe 路径>).VersionInfo.FileVersion 读取文件版本。
保留已有设置和登录启动登记。启动会启用音量保护，启动前先取得授权。
通过我已有的 Skill 管理方式单独安装 earmuff Skill。若没有，请先询问，建议使用
npx skills add Hezric/Earmuff -g（Vercel skills CLI，https://github.com/vercel-labs/skills；
要求 Node.js 22.20 及以上）。确认安装位置和完整内容。
```

## 默认设置

用音箱时听着舒服的音量，换成耳机可能就太响了。Windows 音量合成器调整设备当前的音量。如果其他程序随后调高音量，Earmuff 会自动把它降下来。使用默认设置时，Windows 音量滑块会这样变化。

| 调整前 | 受保护的设备 | 未受保护的设备 |
| --- | --- | --- |
| 30% | 30% | 30% |
| 60% | 42% | 60% |
| 100% | 10% | 100% |

滑块上的百分比不能用来测量声压。

单击托盘图标可选择要保护的设备，右键可暂停、恢复或退出。重启后会自动恢复保护。设置默认保存在 `%APPDATA%\Earmuff\Earmuff.toml`。

## 便携设置

Scoop 会自动启用便携数据。手动使用时，先停止程序，在 exe 旁建立空文件 `portable`，设置便会改用旁边的 `data/Earmuff.toml`。迁移现有设置或了解交互与暂停细节前，请阅读下方说明。

[使用与行为](https://github.com/Hezric/Earmuff/blob/main/docs/features/volume-guard.md)

便携包的 `licenses/` 中附有许可声明。
