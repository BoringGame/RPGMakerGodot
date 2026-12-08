# 项目文件与 git

工具包做的游戏就是**一堆普通文件**：可读、可 diff、可合并的 JSON，以及图块用的 Godot 场景。没有单一的二进制数据库，所以和 git 等版本控制配合得很好。

## 各文件在哪

```
rpg/
  project.json          游戏设置：风格、规则系统、启用的扩展、场景、菜单……
  state.json            开关与变量的定义（名称、标签、类型、初始值）
  common_events.json    公共事件
  map_index.json        地图树（顺序、父子关系、收藏）
  profile.json          项目的风格（2000/2003、VX/Ace 或 MV）；可选 "move_speeds"，用你自己的六档移动速度（格/秒）
  extensions.json       插件与扩展设置（有设置时才存在）
  database/
    actors.json  classes.json  skills.json  items.json  weapons.json  armors.json
    enemies.json  troops.json  states.json  tilesets.json  system.json  types.json  terms.json
    （以及插件记录类型，例如 quests.json）
  maps/
    <id>.tscn           地图的图块（只有 TileMapLayers）
    <id>.map.json       地图属性
    <id>.events.json    地图事件
  rules/<name>/         规则系统（rules.json，可选 rules.gd）
  tileset_overrides/    你对图块集通行性与标记的修改
  generated/            工具包自行重建的缓存（图块集贴图）
assets/<pack>/          美术与音效，每个素材包一个文件夹，含 pack.json（许可信息）
extensions/<id>/        你自己的扩展（manifest.json、指令、脚本）
```

- ID 在任何地方都是名字（`town`、`elder`、`potion`），所以引用读起来清楚，重排顺序也不会失效。
- 所有 JSON 都以**稳定的键顺序**和制表符写入，因此一处改动就是一目了然的小 diff。
- 所有文件都以安全方式写入：先写临时文件，再移动到目标位置。如果 Godot 中途停止，下次启动时编辑器会提示恢复。

## 与 git 配合

- 提交 `rpg/`、`assets/`、`extensions/`、`addons/` 和 `project.godot`。
- 忽略 `.godot/`（Godot 的导入缓存）和你的构建目录。
- 如果你导入了 RPG Maker 文件，请考虑它们是否适合放进公开仓库：它们受 RPG Maker 许可约束。工具包自带的 `.gitignore` 已排除 RPG Maker 数据文件、`gm.dls` 和音源库文件。
- 编辑器打开期间磁盘上的文件发生变化时（`git pull`、切换分支），RPG 标签页会重新载入。如果你对同一张地图有未保存改动，它会询问以哪个版本为准。
- 两人编辑**不同的地图**永远不会冲突：每张地图各有三个文件。对同一数据库文件的改动则像普通 JSON 一样合并。

## 玩家的文件

游戏写入 Godot 的用户目录（`user://`），绝不写在游戏旁边：

| 文件 | 内容 |
| --- | --- |
| `user://saves/` | 存档位。每个存档带版本号，读取旧存档时会自动迁移 |
| `user://rpg_options.json` | 玩家的设置（音量、文字速度、插件行） |

在 Windows 上，除非项目自定义了目录，`user://` 就是 `%APPDATA%\Godot\app_userdata\<项目名>\`。

## 手动编辑 JSON

可以。编辑器会发现并重新载入。事件编辑器里的 **打开 JSON** 会显示事件数据，数据库的 **JSON Schema** 按钮会写出一份 schema，让 VS Code 能补全并校验事件文件。指令的数据结构见[事件指令参考](Event-Command-Reference.md)。
