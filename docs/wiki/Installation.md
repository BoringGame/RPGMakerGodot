# 安装

你只需要两样东西：**Godot 4.5.1** 和**本工具包**。其余一概不需要：工具包是纯 GDScript 实现的，没有额外的模块、插件或程序要装。

## 1. 获取 Godot

1. 从 <https://godotengine.org/download> 下载 **4.5.1**。标准版就够用，.NET 版也可以，但工具包不使用 C#。
2. 解压到任意位置。Godot 无需安装；`.exe`（Windows）、`.app`（macOS）或二进制文件（Linux）直接运行即可。

更早版本的 Godot 未经验证。测试运行器使用了 4.5 新增的 `Logger` API。

## 2. 获取工具包

可以克隆仓库：

```bash
git clone https://github.com/barnstorm/rpgodot_mkr.git
```

也可以在仓库的 GitHub 页面上点 **Code > Download ZIP** 然后解压。

你拿到的文件夹既是工具包，也是一个小的示例游戏 *Sample Quest*：

| 文件夹 | 内容 |
| --- | --- |
| `addons/rpg/` | 工具包本体：运行时、RPG 标签页及其编辑器、导入器、插件 |
| `addons/rpg_database/` | Database（数据库）标签页 |
| `assets/starter/` | 入门美术与音效（CC0，由工具包自带脚本生成） |
| `rpg/` | 示例游戏的数据：地图、事件、数据库、规则 |
| `extensions/project/` | 示例游戏自己的自定义指令 |
| `scenes/` | 一个钓鱼小游戏，作为自定义场景的范例 |
| `tests/`、`tools/`、`docs/` | 测试、辅助脚本与文档；永远不会被打包进导出的游戏 |

## 3a. 打开示例游戏

1. 启动 Godot。在项目管理器中点 **导入**，选择你下载文件夹中的 `project.godot`，然后点 **导入并编辑**。
2. 首次打开时，Godot 会导入所有图片和音效，大概需要一分钟。
3. 窗口顶部、*2D*、*3D*、*Script*、*AssetLib* 旁边会出现 **RPG** 和 **Database** 两个标签页。
4. 点 **▶ 试玩**（RPG 标签页右上角）或按 **F9**，就可以玩 *Sample Quest* 了。

如果没有看到 RPG 标签页，打开 *项目 > 项目设置 > 插件*，勾选 **RPG Kit**。它会顺带把 Database 插件一起打开。

![RPG 标签页与示例的城镇地图](images/editor_rpg.png)

## 3b. 从零开始做自己的游戏

在示例的 **RPG** 标签页中，选择 **项目 > 新建项目…**。输入游戏名称，在示例之外选一个空的（或新建的）文件夹，选择一种风格，然后点 **创建项目**。工具包会把自己和入门素材复制过去，生成初始数据库和第一张地图，并在另一个 Godot 编辑器窗口中打开新游戏。如果你不想立刻打开，可以取消勾选 **在另一个编辑器窗口中打开新项目**，之后再打开它的 `project.godot` 即可。

要把工具包加进已经建好的 Godot 项目：

1. 在项目管理器中点 **创建**，选一个空文件夹，创建项目。渲染器对 2D 影响不大；示例用的是 *Compatibility*。
2. 关闭 Godot。把下面这些文件夹从工具包复制到你的项目文件夹里，保持原有路径：
   - `addons/rpg/`
   - `addons/rpg_database/`
   - `assets/starter/`（入门美术与音效；如果你打算导入自己的素材，可以不放）
3. 重新打开项目。在 *项目 > 项目设置 > 插件* 中勾选 **RPG Kit**。这会添加 `RPG` 自动加载，并启用 Database 标签页。
4. 点 **RPG** 标签页，它会显示 *开始一个新的 RPG*：

   ![开始一个新的 RPG](images/welcome.png)

5. 输入游戏名称，选择一种**风格**：

   | 风格 | 游戏画面 | 类似 |
   | --- | --- | --- |
   | RPG Maker 2000 / 2003 | 320×240 | RPG Maker 2000 与 2003 |
   | RPG Maker VX / VX Ace | 544×416 | RPG Maker VX 与 VX Ace |
   | RPG Maker MV | 816×624 | RPG Maker MV 与 MZ |

   ![VX / VX Ace 风格的项目（544×416）](images/vx_map.png)

   风格决定画面尺寸、窗口尺寸（小分辨率会放大 2–3 倍），以及导入的 RPG Maker 图集如何切分。入门美术是 2000 风格（16 px 图块，A、B、C 三组调色板标签），在每种风格下都可用，在 VX 和 MV 项目中会被放大绘制以适配。调色板跟随各自的图块集，因此导入的 VX/MV 图块集显示为 RPG Maker 的 A、A5、B–E 标签。

6. 点 **创建 RPG 项目**。工具包会写入初始数据库（一名主角、职业、技能、物品、怪物）、*Classic* 规则系统，以及第一张地图，全部放在 `res://rpg/` 下。如果项目还没有主场景，它会把工具包的游戏场景设为主场景，这样立刻就能试玩。

接下来可以看 [编辑器导览](A-Tour-of-the-Editor.md)，或者直接跳到 [第 1 课](Lesson-1-Your-First-Map.md)。

## Linux 与 macOS

凡是 Godot 能运行的系统，工具包的运行表现都一致。只有一处不同：**MIDI 音乐**。在 Windows 上，`.mid` 文件默认用 Windows 自带的 `gm.dls` 音源库渲染；在其他系统上则使用工具包内置的乐器。若想让每台电脑出来的音乐都一样，请使用 soundfont 文件并把它复制进项目（见 [MIDI 音乐](MIDI-Music.md)）。

## 更新工具包

你的游戏数据放在 `rpg/`（以及 `assets/`、`extensions/`）里，永远不在 `addons/` 里面。要更新，先关闭 Godot，用新版本替换 `addons/rpg/` 和 `addons/rpg_database/`，再重新打开项目。更新前请把项目放进 git（或做个备份），方便回退。玩家的存档带有版本号，载入时会自动迁移。

## 可选：运行测试

贡献者，或任何想确认一切正常的人，都可以运行测试套件。见 [测试工具包](Testing-the-Kit.md)。
