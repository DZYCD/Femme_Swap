# 更新日志

## v1.0.0 — 2026-12-10

首个发布版。

### 功能

- **视频替换**（62 段）：基于社区 MovieSwap 脚本，覆盖 Fam / Player / Event / Logo 全部四类
- **立绘替换**（2 张）：基于社区 FamSwap 脚本，吧台 `bar.png`（2220×4312 透明）+ 桌面 `game.png`（1920×1080 绿幕）
- **一键安装**：自动定位 Steam 游戏目录（注册表 + `libraryfolders.vdf` 多库扫描），免联网（UE4SS 已内置）
- **安全卸载**：改动的文件移到 `%TEMP%\pukey_movswap_backup_*`，不删除
- **存档隔离**：`isolated_start.cmd` 拍快照 / `restore_save.cmd` 回退，安装时自动存基线
- **文件名校验**：61 个合法名白名单，写错名字会黄色告警
- **分类投放**：`videos\` 下按 Fam / Player / Event / Logo 分子目录，自动镜像到游戏路径
- **不含示例素材**：仓库与发布包都不附带示例立绘，避免与具体角色素材绑定
- **纯英文命名**：所有文件与目录名均为 ASCII，无中文路径，解压/传输/版本管理不会乱码

### 已知限制

- 只支持替换**视频**和**两张平面立绘**，不能替换 `.ucas` 里的其它 cook 资源（骨骼、UI、音效、蓝图）
- 口型贴图、眨眼贴图、Paper2D 翻页动画无法替换
- `bar.png` 必须带透明通道，否则整块矩形会盖住背景
- 游戏更新后 UE4SS 版本可能需要跟进

### 内置版本

| 组件 | 版本 |
|---|---|
| UE4SS | v3.0.1-1212-gd4aebbf0 |
| MovieSwap | PUKEY-Mods 主线（未改动） |
| FamSwap | PUKEY-Mods 主线（未改动脚本，仅提供 settings.lua） |
