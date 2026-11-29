# Notepad++ local clean build

Notepad++ 上游 GPLv3 源码的非官方干净构建。这个 fork 与 Notepad++ 官方项目无隶属关系。

[![Clean build release](https://github.com/yinlichaoxi007/notepad-plus-plus/actions/workflows/clean-release.yml/badge.svg?branch=clean)](https://github.com/yinlichaoxi007/notepad-plus-plus/actions/workflows/clean-release.yml)

- 默认分支：`clean`
- 最新发布：[Releases](https://github.com/yinlichaoxi007/notepad-plus-plus/releases)
- 上游源码：[notepad-plus-plus/notepad-plus-plus](https://github.com/notepad-plus-plus/notepad-plus-plus)
- 许可证：[GNU General Public License v3](LICENSE)

## 构建内容

- 基于上游源码编译的 x64 便携版和所有用户安装包；
- 移除 About 对话框中的外部链接调用，并清理相关历史注释；
- 安装包可选安装经典资源管理器右键菜单（默认勾选，`NppShell`，GPLv3）；不包含未签名的 Windows 11 MSIX 稀疏包；
- 用中性说明替换上游 `change.log` / `readme.txt`；
- 禁用自动更新，不打包 `updater\gup.exe`；
- 不改编辑器核心的编码、语法高亮、大文件处理和插件 API。

## 构建与维护

完整说明见 [`local-build/README.md`](local-build/README.md)。

```powershell
# 同步上游并重建
.\local-build\sync-upstream.ps1

# 只构建 portable 版
.\local-build\build-clean.ps1

# 构建安装包（需要 NSIS）
.\local-build\build-installer.ps1

# 更新已安装的便携版
.\local-build\update.ps1 -InstallDir 'D:\Apps\Notepad++-local-x64'
```

打 tag（例如 `v8.9.9.1-clean.1`）会触发 `Clean build release` 工作流，自动构建并上传便携 zip、安装包和 SHA256 到 GitHub Release。

安装包按所有用户安装到 `C:\Program Files\Notepad++ Local`，需要管理员权限；安装版设置保存在 `%APPDATA%\Notepad++`。组件页可选右键菜单、自动补全、函数列表、本地化、主题、用户定义语言和桌面快捷方式，其中右键菜单默认勾选；Windows 11 上右键菜单可能在“显示更多选项”里。安装器未签名，Windows SmartScreen 可能提示。

## 说明

这是非官方构建。再分发时请保留 GPLv3 `LICENSE` 和对应源码。
