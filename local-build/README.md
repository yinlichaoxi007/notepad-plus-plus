# Notepad++ local clean build

Notepad++ 上游 GPLv3 源码的个人干净构建。仓库是一个公开 fork：

- fork：`https://github.com/yinlichaoxi007/notepad-plus-plus`
- 上游：`https://github.com/notepad-plus-plus/notepad-plus-plus`

## 分支约定

- `master`：与 `upstream/master` 保持一致，不提交本地改动。
- `clean`：本地干净构建分支，包含 About 对话框清理、发布说明替换和 `local-build` 脚本。

同步上游时只 rebase `clean`，不要把本地提交放到 `master`。

## 首次构建

```powershell
git switch clean
.\local-build\build-clean.ps1
```

输出：

- `dist\Notepad++-local-x64\` — portable 目录
- `dist\Notepad++-local-x64.zip` — 压缩包
- `dist\SHA256.txt` — 压缩包 SHA256

构建脚本按自身位置解析仓库根目录；MSBuild 通过 `vswhere` 自动发现，也可以用 `-MsBuild <path>` 覆盖。

## 安装包

需要 NSIS（`makensis`）。先完成 portable 构建，再执行：

```powershell
.\local-build\build-installer.ps1
```

输出：

- `dist\Notepad++-local-x64-setup.exe` — Windows 安装包
- `dist\SHA256.txt` — 同时包含 zip 与安装包的 SHA256

安装包会把 `local-build\context-menu\nppShell` 编译成 x64 的 `contextMenu\NppShell.dll`，作为可选组件提供；没有打包 Windows 11 的 MSIX 稀疏包。

安装包特性：

- 安装到 `C:\Program Files\Notepad++ Local`，所有用户可用，需要管理员权限；
- 安装版不包含 `doLocalConf.xml`，设置保存在 `%APPDATA%\Notepad++`，卸载时保留；
- 便携版仍使用目录内配置，两者互不影响；
- 组件页可勾选：资源管理器右键菜单（默认勾选）、自动补全、函数列表、本地化、主题、用户定义语言、桌面快捷方式；
- 右键菜单为经典菜单；Windows 11 上可能在“显示更多选项”里；
- 安装器未做代码签名，Windows SmartScreen 可能提示。

## 同步上游

```powershell
.\local-build\sync-upstream.ps1
```

脚本会：

1. 检查工作区干净；
2. `git fetch upstream master`；
3. 切到 `clean`；
4. `git rebase upstream/master`；
5. 重新执行 `clean-ui.ps1`；
6. 重建并打包。

如果 rebase 冲突，按 Git 提示解决后执行 `git rebase --continue`，再重跑脚本。需要把 `clean` 推到 fork 时加 `-Push`，会用 `--force-with-lease`。

## 发布

打 tag 即可自动构建并发布：

```powershell
git tag -a v8.9.9.1-clean.1 -m "Notepad++ local clean build 8.9.9.1"
git push origin v8.9.9.1-clean.1
```

GitHub Actions 的 `Clean build release` 工作流会：

1. 在 `windows-latest` 上编译 x64 Release；
2. 生成 `dist\Notepad++-local-x64.zip`、`dist\Notepad++-local-x64-setup.exe` 和 `dist\SHA256.txt`；
3. 创建或更新同名 GitHub Release，并上传这三个文件。

也可以在 Actions 页面手动运行该工作流，只构建并上传 artifact，不创建 Release。上游自带的 `CI_build` 已限制为只在 `master` 分支运行，不会在 `clean` 或 tag 上重复构建。

## 更新已安装的 portable 版本

```powershell
.\local-build\update.ps1 -InstallDir 'D:\Apps\Notepad++-local-x64'
```

脚本会读取 GitHub Releases、下载 zip、校验 SHA256、备份旧目录、覆盖式解压，并保留 `config.xml`、`session.xml`、`plugins` 等用户数据。Notepad++ 正在运行时会拒绝更新。

只检查最新版本、不下载：

```powershell
.\local-build\update.ps1 -CheckOnly
```

私有镜像或 API 限流时可传 `-Token`，或设置 `GITHUB_TOKEN`。

## 说明

- 这是非官方构建；再分发时保留 GPLv3 `LICENSE` 和对应源码。
- 自动更新已通过 `disableNppAutoUpdate.xml` 禁用，不打包 `updater\gup.exe`。
- `clean-ui.ps1` 会删除 About 对话框里所有生效或注释掉的外部链接调用，并清空 About 资源块中的历史注释；如果上游改了布局，脚本会直接报错，需要按新布局调整正则。
- 发布说明使用 `local-build\assets` 下的中性文件，不随包携带上游 `change.log` / `readme.txt`。
