# 导入 RPG Maker 素材

如果你拥有 RPG Maker，就可以把它的美术和音效搬进工具包项目：来源可以是 **RTP**（RPG Maker 随附的美术与音效包），也可以是某个 RPG Maker **工程**文件夹。工具包从不下载或捆绑 RPG Maker 文件；它只是把你本机文件夹里的文件复制进你的项目。

> **许可。**导入的文件仍受 RPG Maker 的许可（EULA）约束。发布使用这些素材的游戏前请先确认条款。工具包仓库不包含任何 RPG Maker 文件。

## 支持的版本

| 版本 | 识别方式 | 生成的图块集 |
| --- | --- | --- |
| RPG Maker 2000 / 2003 | 根目录下存在 `ChipSet`、`CharSet`、`FaceSet` 或 `Monster` 文件夹 | 每个 ChipSet 文件一个（A、B、C 与 Anim 调色板标签） |
| RPG Maker XP | 含 `Autotiles` 或 `Windowskins` 的 `Graphics/`，或 256 px 宽的图块集 | 工程：按 `Data/Tilesets.rxdata` 中每个图块集生成一个，包含名称、七个自动图块，以及通行性、优先级和地形标签。RTP 没有数据库：每个图块集文件生成一个，只有在文件名足够明确时才配对自动图块（会标注为推测） |
| RPG Maker VX / VX Ace | 其他情况下含 `Graphics/` | 按名称前缀生成：`Outside_A1` … `Outside_E` 合成图块集 `outside` |
| RPG Maker MV / MZ | 存在 `img/` 文件夹 | 使用 RPG Maker 自身的图块集、名称以及 `data/Tilesets.json` 中的通行性 |

导入器已在官方 2000、2003、XP 和 VX Ace 的 RTP 以及真实的 MV 工程上运行过。MZ 尚未在真实文件上测试。

## 导入

![工具 > 资源](images/editor_tools_resources.png)

1. 打开 **工具 > 资源**，点 **导入 RPG Maker 项目或 RTP 文件夹…**
2. 选择文件夹：RTP 的文件夹，或工程的文件夹。直接选它的 `Graphics` 或 `img` 文件夹也可以；会使用其上级目录，这样音频也能一并带上。
3. 导入器在写入任何东西之前会先给出**计划**：识别到的文件夹类型、将要复制的文件（不想要的可以取消勾选）、将创建的图块集、跳过什么及原因，以及所有只能推测的部分。你可以修改**素材包名称**，也就是文件写入的文件夹。
4. 点 **导入**。文件会进入 `assets/<素材包>/…`，按工具包的文件夹命名（CharSet、FaceSet、Monster、Music、Sound…），素材包会连同许可信息显示在资源页上。

   ![导入计划](images/tools_agent_rm_import.png)

## 会转换的内容

- **BMP 和 JPG** 图像会转换为 PNG。
- **2000/2003 透明色**：RPG Maker 在角色图集、图块集、头像集、怪物、系统图形和图片中把调色板 0 号色画成透明。导入器会把这份透明写进副本，因此不会出现背景方块。
- **角色图集与头像集**按对应版本的切法切开：2000/2003 的 CharSet、XP 的单角色图、VX/MV 的 8 人图与 `$` 单角色图、96 与 144 px 的头像。
- **窗口皮肤**：2000/2003 的系统图形、XP 的 Windowskins 以及 VX/MV 的 Window.png。
- **侧视战斗图**：2003 的 BattleCharSet 与 MV/MZ 的 `sv_actors` 会放到 `BattleCharSet/`，供侧面视角战斗使用。
- **游戏结束图片**放到 `GameOver/`。
- **MIDI** 音乐会复制过来，并在 Godot 导入时渲染成音频（见 [MIDI 音乐](MIDI-Music.md)）。无法读取的 MIDI 文件会被跳过并说明原因。

## 图块

- **2000/2003**：ChipSet 的自动图块（水面、深水、地面）会被解码，包括动态水面以及深浅水交界处的混合块。
- **XP**：每个图块集的七个自动图块，加上 8 列图块图。
- **VX / VX Ace / MV / MZ**：A1（动态水面与装饰）、A2（地面）、A3（建筑）、A4（墙）、A5 与 B–E。深海、A1 装饰以及可透视的 A2 图块（灌木、森林、洞）会绘制在隐藏的底层之上，与 RPG Maker 的层叠方式一致。
- **通行性**：MV/MZ 读取 `data/Tilesets.json`；XP 工程读取 `Data/Tilesets.rxdata`。VX 与 VX Ace 的图块集设置保存在工具包不读取的二进制数据库里，所以它们的图块初始为推测设置。请在 RPG 标签页用 **图块** 检查（[第 1 课](Lesson-1-Your-First-Map.md)）。你的修改保存在 `rpg/tileset_overrides/`，重新导入后依然保留。

## 会跳过的内容

工具包没有对应位置的文件夹会被列出并说明原因，例如战斗动画图、侧视敌人图和第二战斗背景。加密文件（MV/MZ 的 `.rpgmvp`、`.rpgmvo`）和 XYZ 图片也会跳过。RPG Maker 的地图、事件和数据库（`.lmu`、`.ldb`、`.rvdata2`…）**不会**被转换；导入器只搬运美术和音效。

## 使用导入的美术

- 图块集出现在 **数据库 > 图块集** 和每张地图的 **属性** 中。
- 角色、头像、怪物、图片、音乐和音效会出现在所有选择器里。
- 项目的**风格**（创建时设定）决定画面尺寸。跟着 VX 和 VX Ace 教程做时，请使用 *VX / VX Ace* 风格。
- 在 *数据库 > 系统 > 图标图集* 里，可以选用一张按 RPG Maker IconSet 布局的图标图集；之后图标编号就会与该图集对应。

## 不导入也能检查文件夹

供贡献者使用：`tools/rm_real_import_check.gd` 会把你自有的文件夹导入到 `user://rm_real_check`（不进入项目），构建所有图块集并渲染一张总览图。

```bash
godot --headless --path . --script res://tools/rm_real_import_check.gd -- --folder="C:/path/to/RTP"
```
