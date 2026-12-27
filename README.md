![工研连接器 · 工程软件检测与连接诊断](assets/engineering-workshop.jpg)

# 工研连接器 · 桌面版

Windows x64 · V0.5.2 · 公开测试版

这是 ChatGPT / Codex 桌面端的本地插件市场。可从侧边栏查看 31 个工程软件条目、启用内置适配器、查询已运行的 CAD 实例或检查本地文件。使用系统 .NET Framework 4.8，不需要 Python、额外 MCP 服务或连接器授权码。工程软件本身仍须合法安装和许可。

## 在桌面端安装

1. 在支持本地插件的桌面客户端中，进入「自定义 → 插件 → 添加插件市场」。复制下方标识。
2. 添加后找到「工研工具市场 · 桌面版」，选择「工研连接器 · 桌面版」并安装，允许本地执行。
3. 使用客户端的固定功能添加到侧边栏。点击图标后选择软件，点击「诊断」查看配置，点击「连接检查」只读查询已运行实例。无需发送对话命令。若入口未刷新，完全退出再打开客户端。

```text
wangzhiyang822/engineering-workshop-marketplace
```

如果客户端要求完整 URL，请用 [Git 仓库地址](https://github.com/wangzhiyang822/engineering-workshop-marketplace.git)。在线安装需要客户端能访问 GitHub 和 Git。若已用本地路径添加同名市场，请先备份配置，在市场管理中移除旧来源后再添加 Git 来源。组织策略或客户端版本可能限制本地执行和侧边栏功能。

## 安装和升级脚本

有 Codex CLI 的用户可下载 [Install-Workshop.ps1](https://github.com/wangzhiyang822/engineering-workshop-marketplace/releases/latest/download/Install-Workshop.ps1)。检查脚本来源后，在脚本所在目录的 PowerShell 中按需运行其中一行。脚本调用 Codex，仅处理本市场；会核对证书指纹、签名清单和插件文件。Check 检查已获取的市场副本，不会刷新远端。

```powershell
.\Install-Workshop.ps1 -Action Install
.\Install-Workshop.ps1 -Action Check
.\Install-Workshop.ps1 -Action Update
```

若系统不允许运行脚本，请使用桌面端安装方式，不要绕过组织策略。也可直接使用 Codex CLI。

```powershell
codex plugin marketplace add wangzhiyang822/engineering-workshop-marketplace
codex plugin add workshop-desktop@engineering-workshop-marketplace
```

## 版本更新

点击面板「设置 → 检查更新」，插件会从 GitHub 获取最新发布信息并核对更新清单签名。发现新版后，在客户端升级此 Git 市场并更新插件，或使用上面的 Update 命令。完成后重新启动客户端。检查更新不会自动替换程序。离线 ZIP 来源无法通过 Git 升级，需要下载新包重新安装。

## 离线 ZIP 和签名

从 [最新发布页](https://github.com/wangzhiyang822/engineering-workshop-marketplace/releases/latest) 下载名称含 windows 的 ZIP、update.json、update.sig、publisher.cer 和 verify-release.ps1。不要使用 GitHub 自动生成的 Source code 压缩包代替签名安装包。验证后解压至长期保留的文件夹，在添加市场时选择含 .agents 的根目录。EXE 是后台服务，无须手动双击。

本版本使用自签名测试证书，Windows 默认不信任，无可信时间戳。不要把证书加入受信任根，不要关闭安全防护。首次安装时通过独立可信渠道确认脚本和公钥证书 SHA-256 指纹。在下载目录使用 PowerShell 7 验证 ZIP。

```powershell
.\verify-release.ps1 -Folder (Get-Location).Path -CertificateSHA256 5BD8FB91564A7A26E5AB0EFF8785D7E02157FC88EFC5FC4C9A119C8C003ACBFC
```

## 功能边界

| 能力 | 软件 |
|---|---|
| 只读查询运行实例 | SolidWorks、AutoCAD、Origin。Origin 部分版本只能识别运行进程 |
| 离线文本统计 | Abaqus 和 CalculiX 的 INP 段数、KiCad 标记行数。上限 32 MiB，不能当作节点或元件总数 |
| 文件头检查 | COMSOL、Ansys Workbench、Fluent、ICEM、AEDT。只查看大小及 ZIP、XML、HDF5 文件头 |
| 目录与安装线索 | 其余 20 项，无具体业务操作接口 |

当前不建模、不提交求解、不控制工业设备。检测依赖常用进程名、Windows 注册表和 PATH，可能误判。指定路径仅辅助识别，不会自动打开文件或切换运行版本。

配置保存在当前用户 LocalAppData 下的 EngineeringWorkshop/Desktop。手动检查更新会访问 GitHub，文件检查不上传工程文件。输入路径和工具结果可能由宿主处理。请勿提供敏感数据。

本仓库仅分发安装所需文件和文档，不包含开发源码或厂商软件。

## 0.5.2 启用与连接

检测到受支持的软件后自动启用。手动启停优先，修改或清除路径不改变选择。可在指定程序位置中恢复自动启用。待安装表示未检测到程序，可指定路径。手动启用离线检查可独立使用。

诊断只检查配置。连接检查只查询已运行实例，不会启动软件。已连接表示上一次检查成功，刷新后需要重新检查。仅目录项没有操作接口。升级前请先正常退出占用旧版本的客户端。
