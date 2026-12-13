# RPG Kit（暂定名）

在 **Godot 4.5** 里复刻 RPG Maker 式的工作流，依据 `Godot as RPG Maker Design Spec.md` 构建：

- 自动图块地图绘制，或者用一张整图做成的 [图片底图地图](docs/wiki/Image-Backed-Maps.md)：在图上手绘通行度，并留出可以走到其后方的前景
- 用表单和快速事件模板搭建的事件
- JSON 数据库
- 一套默认运行时（对话框、菜单、商店、存档、横版或侧视战斗、回合制或 ATB），你可以用普通的 Godot 场景和脚本一块块替换掉

这个文件夹既是一个 Godot 工程，也是本插件自身的开发目录：

- `addons/rpg/` 和 `addons/rpg_database/` 就是插件本体。
- `rpg/`、`assets/`、`extensions/project/` 和 `scenes/` 是一个小示例游戏 *Sample Quest*。

**文档：** [wiki](docs/wiki/Home.md) 里有安装说明、八节循序渐进的教程（地图、事件、剧情、过场、数据库、战斗、发布）、图片底图地图，以及一份参考手册。

从没做过游戏？先看 [addons/rpg/docs/MAKER_GUIDE.md](addons/rpg/docs/MAKER_GUIDE.md)。

| 地图编辑器 | 事件模式与通行度叠加显示 |
| --- | --- |
| ![地图编辑器](tools/shots/editor_map.png) | ![事件模式](tools/shots/editor_event.png) |
| **游戏内** | **菜单** |
| ![小镇](tools/shots/play_walk.png) | ![菜单](tools/shots/play_menu.png) |
| **战斗** | **工具：事件搜索** |
| ![战斗](tools/shots/battle2.png) | ![事件搜索](tools/shots/tools_search.png) |
| **真实 Godot 编辑器里的 RPG 标签页** | **数据库标签页** |
| ![RPG 标签页](tools/shots/editor_real_rpg.png) | ![数据库标签页](tools/shots/editor_real_database.png) |
| **事件编辑器（真实编辑器）** | **工具窗口（真实编辑器）** |
| ![事件编辑器](tools/shots/editor_real_event.png) | ![工具](tools/shots/editor_real_tools.png) |

这些截图由 `tools/screenshot.gd` 和 `tools/editor_preview.gd` 生成（见 *测试*）。后四张来自真实编辑器，使用 `RPG_EDITOR_SHOT=<文件夹>` 截取。

## 环境要求

- Godot **4.7.2**（标准版或 .NET 版均可；本插件是纯 GDScript）。更早的版本面向 4.5.1，插件本身仍支持 4.5 以上；当前工程在 4.7.2 稳定版上验证过。测试运行器用到了 4.5 引入的 `Logger` API。
- 没有其他依赖。`assets/starter/` 里的初始美术和音效由 `tools/generate_starter_assets.gd` 生成，并已捐献到公有领域（CC0）。
- 初始图标（物品、武器、防具、技能、状态、属性）由 `tools/generate_icons.gd` 生成，同样是 CC0：是我们自己画的像素图，不是 RPG Maker 的图标。数据库记录用 **图标** 字段来选（图标表按格选取，可按名字搜索）。菜单、商店、战斗列表和 `\I[n]` 文本代码都会绘制它们。*系统 > 图标表* 可以换用另一张 IconSet 风格的图标表；关掉 *系统 > 显示图标* 就回到没有图标的旧样式。

## 语言与本地化

界面文字和游戏内容是两层语言。

**编辑器界面语言跟随 Godot 自己的语言设置**（*编辑器 > 编辑器设置 > 界面 > 编辑器 > 语言*）。插件没有单独的语言开关：Godot 是中文，菜单和数据库就是中文；Godot 是英文就是英文。切完需要重启 Godot（Godot 自己的界面语言本来也要重启）。插件只有 `en` 和 `zh_CN` 两张表，Godot 设成日语、法语等语言时显示英文。

`rpg/project.json` 的 `fallback_locale` 只管一件事：运行时 `RPGI18n.T()` 拿它当兜底语言——命令错误消息、扩展 UI 标签这类不来自术语表的文字。玩家在游戏里看到的固定文字（菜单、战斗指令、属性名、商店、存读档、选项）全部来自 `rpg/database/terms.json`，属于内容，跟这个字段无关。旧工程里的 `ui_locale` 仍然会被读到（新字段优先），不用改文件。

- `addons/rpg/i18n/locales.json` 是语言注册表：列出每种语言的代码、显示名、表路径和默认语言。`RPGI18n.for_editor()` 把 Godot 的编辑器语言映射到注册表里的代码，没有对应表时用英文源串。无头测试运行器会把语言固定为 `en`，这样针对英文源串的断言仍能通过。
- 翻译一条界面文字，就是在 `addons/rpg/i18n/ui_text.tsv` 里加一行：第一列是英文源串，其后每列一个语言代码（当前为 `source<TAB>zh_CN`）。用 `godot --headless --path . --script res://tools/build_i18n.gd` 重新生成每种语言的 `<locale>.json`，然后在显示处调用 `RPGI18n.T()` / `TF()` / `TS()`。新增一种语言 = 在 `locales.json` 里注册一项，再在 TSV 里加一列。格式占位符（`%s`、`%1`）必须与源串一致；TSV 里的换行写作 `\n`。运行 `tools/check_i18n.gd` 可以查出占位符不匹配、表与 TSV 不同步、注册表与 TSV 列不一致，以及没有走翻译的界面字面量。
- 校验器的 `problem()` 和 `RPGResult.error()` 收到的是**已经填好值**的消息，它们走 `RPGI18n.TM()`：先精确查表，再用表里的占位符行做模板匹配。所以这两处的消息要整行放进 TSV（带 `%s` / `%d`），不要在调用点手工拼中文。
- 命令摘要的句式放在 `addons/rpg/i18n/summary_rules.json` 里（`timer` 和 `summary` 两段），不写在 GDScript 中。

**游戏内容**（角色名、道具名、台词、地图名、术语）没有语言设置：`rpg/**/*.json` 里写什么就显示什么。

- 用哪种语言写作由你决定。示例工程是**中文**，新建工程按对话框里选的语言生成——选简体，数据库、地图名和术语都是中文；选英文就是英文。生成出来的工程只有一份该语言的文件，没有 `rpg/locales/` 目录。
- 想换内容语言就直接改文件：编辑器和文本编辑都行，改完重启游戏。没有“切到某种语言只存差量”的模式，一个数值只有一处，不用改两遍。
- 示例工程里保留了一份 `rpg/locales/en/` 的英文文本，作为以后做英文版的素材；当前版本不读取它，游戏始终显示中文。
- 数据库、开关变量、公共事件、地图和地图事件的编辑器都直接读写这些文件。

- **永远不要本地化稳定 ID。** `hero`、`potion`、`slime` 这类记录 ID 是事件、存档和测试引用的标识。只翻译显示字段（`name`、`text`、术语），ID、文件路径和命令键保持原样。

## 制作者快速上手

1. 用 Godot 打开这个文件夹。
   - **RPG** 和 **数据库** 标签页会出现在 2D / 3D / 脚本 旁边。
   - 如果没有出现，到 *项目 > 项目设置 > 插件* 里启用 *RPG Kit*。它会顺便打开数据库标签页。
   - 想从示例出发做自己的游戏，在 RPG 标签页选择 **项目 > 新建工程**。输入名称，选一个本工程之外的新文件夹或空文件夹，再挑一个 **风格**：RPG Maker 2000/2003（320×240）、VX / VX Ace（544×416）或 MV（816×624），以及一个**游戏语言**。这会生成一个独立的 Godot 工程，带上本工具包、初始美术、数据库和第一张地图，并在另一个编辑器窗口里打开。游戏语言决定示例数据（角色名、道具、菜单术语、第一张地图名）：选简体就生成中文数据，选英文就生成英文数据，生成的工程只有这一份文件。编辑器界面文字不跟着它走，而是跟随 Godot 自己的语言设置。
   - 想把工具包加到已有的空 Godot 工程里，就把 `addons/rpg/` 和 `addons/rpg_database/` 复制进去（要初始美术再加 `assets/starter/`），启用插件，然后在 RPG 标签页按 **创建 RPG 工程**。
   - 从 RPG Maker 过来？[用 RPG Kit 跟做 RPG Maker 官方教程](addons/rpg/docs/RPG_MAKER_TUTORIALS.md) 把 RPG Maker 的菜单、标签页和命令对应到了 RPG Kit 上。
2. **RPG 标签页：地图编辑器。**
   - 它看起来就像 RPG Maker 的窗口。地图上方是菜单栏（项目、编辑、模式、绘制、图层、缩放、工具、游戏、帮助）和图标工具栏。当你在 RPG 或数据库标签页时，**制作视图** 会隐藏 Godot 自带的面板；在 *项目 > 制作视图* 里可以关掉。
   - 快捷键：F8 打开数据库，F9 或 Ctrl+R 试玩，Ctrl+= / Ctrl+− 缩放。地图树的右键菜单里有 *移动*、*载入示例地图* 和 *生成迷宫*。
   - **左侧：**地图树上方的图块调色板。标签页：2000/2003 图块集是 A、B、C 和 Anim；VX/Ace/MV 图块集是 A、A5、B、C、D 和 E；R 是区域。右键地图树可以新增、复制、删除或编辑地图。
   - **工具栏：**
     - 模式：**地图**（F5）、**事件**（F6）、**区域**（F7）。
     - 工具：铅笔、矩形、椭圆、填充、阴影。
     - **自动图层** 会替你把握每块图块放到正确的层。选 *图层 N* 则单独编辑某一层。
     - **叠加显示** 可显示网格、通行度、区域和地形标记。
   - 右键图块可以取样（吸管）。撤销和重做用的是 Godot 自己的历史记录（Ctrl+Z / Ctrl+Y）。
   - **图块** 打开图块集的图块设置：通行度（可开可关，或按方向设置）、星标、草丛、柜台、梯子、伤害地形和地形标记，和 RPG Maker 的图块集标签页一样。这些设置存在 `rpg/tileset_overrides/` 里，重新导入也不会丢。
3. **事件。**
   - 在事件模式下双击图块即可新建事件，或者右键 > *快速事件* 选择门、宝箱、旅馆、告示牌、商店或传送。
   - 双击事件打开**事件编辑器**：页、条件、外观、触发条件、优先级、移动和命令列表。
   - 每条命令都用表单编辑。也提供了 JSON 视图给进阶用户。
   - 位置类字段（传送、设置事件位置）带 **在地图上点击…**：会打开目标地图，点一下图块即可。
   - 移动路线的 **预览** 会把路径画在地图上。
4. **数据库标签页。** 角色、职业、技能、物品、武器、防具、敌人、敌群（带 **战斗测试**）、状态、术语、系统、图块集，以及开关和变量。
   - 重命名 ID 会更新所有引用。
   - 删除记录会使其 ID 退役，该 ID 永不复用。
   - **规则系统…** 可以切换规则系统，并预览它会影响的每一项能力值、资源、公式和命令。切换前会先写备份，不会删除任何东西。
   - 状态在地图上同样生效。某个状态可以在步行若干步后被 **步行解除**（乘载具不算），也可以 **步行中变化**（RPG Maker 2000 风格：每 N 步造成或回复 HP/MP）。在 VX Ace 风格规则下，再生类特性和每个状态的每回合伤害都按每 20 步结算，状态回合数也会递减。**系统 > 滑坡伤害致战斗不能**（默认关闭）允许这类伤害打倒角色，全队倒下即游戏结束；关闭时至少保留 1 点 HP。伤害地形每步扣 **系统 > 伤害地形** 点 HP，且永远不会打倒任何人。
5. **试玩。**
   - **▶ 试玩** 从标题画面开始。在事件模式下右键图块 > **▶ 从这里试玩**。
   - 试玩前会检查整个工程，包括战斗场景的能力是否被规则系统支持。问题会列出来，并给出 *仍然试玩* 或 *先修复*。
   - 游戏内按键：
     - 移动：方向键或 WASD。奔跑：Shift。确定：Z / Enter / 空格。取消或打开菜单：X / Esc。
   - 仅试玩时：
     - F9 打开调试界面（开关、变量、事件）。事件页会显示你正对着的事件、它的各页，以及是哪个条件让某页不生效。
     - 按住 Ctrl 可以穿墙。
     - F7 显示事件叠加层。
6. **工具**（工具栏菜单）：
   - **事件搜索：**按文字、命令类型或使用到的 ID（含页条件）查找。双击结果即可打开。
   - **音效试听**，可调音量和音高。
   - **资源：**列出素材包及其许可，以及工程用到了哪些文件。**导入 RPG Maker 工程或 RTP 文件夹…** 会把你自己的 RPG Maker 2000/2003、XP、VX/Ace 或 MV/MZ 美术与音效复制进来，并创建图块集记录。对 MV/MZ 还会读取 RPG Maker 自己的图块集和通行度（来自 `data/Tilesets.json`）。MIDI 音乐也会一并复制（见下文的 *MIDI 音乐*）。**MIDI 音色库** 一行决定用哪个音色库渲染 MIDI。
   - **扩展：**启用或禁用，以及 **新建命令…** 创建自定义命令脚本。
   - **导出：**导出检查。双击问题即可跳到对应位置。还有错误时会阻止导出。
   - **制作指南**，以及一个打开 `rpg/` 文件夹的快捷方式。
7. **安全网。**
   - 文件采用原子写入。如果 Godot 在保存中途停止，下次启动时编辑器会提示恢复。
   - 地图文件在编辑器之外被改动（git、文本编辑器）时，会重新载入；若你有未保存的修改，则会询问以哪边为准。
   - 打开 *系统 > 自动存档* 后，每次地图传送后的下一个安全时机，游戏会存到最后一个存档位（“自动”）。

你的游戏就是 `rpg/` 里的一堆普通文件：

- `project.json`、`state.json`、`common_events.json` 和 `database/*.json`
- `maps/<id>.tscn` 只存放图块。
- `maps/<id>.map.json` 存放地图属性。
- `maps/<id>.events.json` 存放事件。

所有 JSON 都以固定键序写出，所以在 git 里 diff 很干净。事件文件的 JSON Schema（供 VS Code 补全）可以用 `RPGSchema.write()` 生成。

### MIDI 音乐

RPG Maker 2000/2003 和 XP 的音乐大多是 MIDI（`.mid`），Godot 无法直接播放。RPG Kit 会在 Godot 导入时，把每个 `.mid` / `.midi` 一次性渲染成普通的 `AudioStreamWAV`（`addons/rpg/import/midi`）。导出的游戏只包含这段音频，不需要合成器。

- **音色库。** 在 *工具 > 资源 > MIDI 音色库* 里设置，或用工程设置 `rpg/audio/sound_bank`。
  - Windows 上默认用系统的 `gm.dls`，也就是 RPG Maker 当年播放 MIDI 用的 Microsoft GS Wavetable 音色集。其他平台默认用内置乐器。
  - `gm.dls` 属于微软，只存在于 Windows。本工具包从不复制它。如果你要用它渲染出的音乐卖游戏，请先确认微软的条款。
  - GeneralUser GS（一个免费的 `.sf2`）是替代选择。把它复制进工程（那一行提供 *复制进工程*，目标为 `res://audio/soundfonts/`），这样每台电脑——包括 Linux 和 macOS——都能渲染出同样的音乐。`.sf2` 不会被打进导出的游戏。
  - 某台电脑上缺失的音色库会回退到内置乐器，并给出一条警告。每个导入的音频流都会记录渲染它时用的音色库（元数据 `rpg_midi_bank`）。
  - 换过音色库后，*重新渲染全部 MIDI* 会重新导入工程里的 MIDI 文件。
- **导入选项**（导入面板）：音色库（留空表示用工程设置）、采样率（默认 32000 Hz）、循环、音量，以及 QOA 压缩。QOA 的体积约为 16 位 PCM 的五分之一：32 kHz 下两分钟的歌约 3 MB，而不是 15 MB。
- **循环。** 歌曲从第一个 CC#111（RPG Maker XP/VX/2003 与 EasyRPG 的约定）或从开头，循环到曲尾。曲尾仍在响的音会被切掉，和 RPG Maker 一样。
- **混响。** 歌曲的平均混响发送量（CC91）会随音频流一起保存。运行时这类音乐会经过一条 “RPG Music Reverb” 总线送到 Master。
- **会渲染的内容。** 音符、音色与音色库、音量、表情、声像、延音踏板、弯音（含 RPN 0 音域）、调制（作为轻微颤音），以及 GM/GS/XG 复位。包络、循环和独占音色类来自音色库。最多同时 64 个发声。
- **不渲染的内容。** 音色库里的合唱、滤波器和 LFO，以及音符进行中的声像变化（声像在音符起始时应用）。
- **速度（tempo）。** RPG Maker 的 MIDI *tempo* 只改速度不改音高。这里的音高设置两者都改，对 OGG 和 WAV 也是如此。
- **渲染耗时。** 每首歌几秒钟（在开发机上用 `gm.dls` 时约为实时的 30–70 倍）。

## 程序快速上手

**`RPG` 自动加载单例。** 游戏代码通过它和运行时打交道：

```gdscript
RPG.set_switch("door_unlocked", true)
RPG.set_variable("fish_caught", RPG.get_variable("fish_caught") + 1)
await RPG.run_common_event("full_heal")
RPG.switch_changed.connect(func(id, on): print(id, on))
```

**自定义事件命令** 放在扩展里。每个工程都有 `extensions/project/`。

- *工具 > 扩展 > 新建命令…* 会写一个可直接修改的脚本，并登记到 manifest 里。你也可以自己往 `manifest.json` 的 `commands` 列表里加脚本。
- 之后这条命令会带着自动生成的表单出现在命令选择器里。
- 例子：[`extensions/project/commands/shake_camera.gd`](extensions/project/commands/shake_camera.gd)：

```gdscript
extends RPGCommand
static func descriptor() -> Dictionary:
	return {"type": "shake_camera", "category": "screen", "label": "Shake camera", "fields": [
		{"key": "strength", "kind": "float", "default": 4.0, "min": 0.0, "max": 32.0},
		{"key": "seconds", "kind": "float", "default": 0.5},
		{"key": "wait", "kind": "bool", "default": true}]}
func run(ctx: RPGContext, args: Dictionary) -> RPGResult:
	var done: Signal = ctx.screen.shake(args.strength, args.seconds)
	if args.wait and not (await ctx.wait_signal(done)).ok:
		return RPGResult.cancelled()
	return RPGResult.ok()
```

命令失败或缺失时的行为：

- 未知或被禁用的命令会保留在数据里。它们显示为不可用并阻止导出；永远不会被删除。
- 扩展出错只会中断它自己那个事件（按 manifest 里的 `error_policy` 处理），并且一定会释放输入锁。

**扩展钩子。** 除了 `commands`，`manifest.json` 还可以声明以下内容（细节和数据结构见 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md#extension-hooks)）：

- **`entry_scripts`**：游戏启动时创建一次的脚本（继承 `RPGExtension`，或任意 Node）。它们会收到 `on_new_game`、`on_game_loaded`、`on_map_entered(map_id)`、`on_map_left`、`on_player_stepped(cell, region, terrain)`、`on_menu_opened` / `on_menu_closed`、`on_battle_started(args)` / `on_battle_ended(outcome, result)`、`on_actor_levelled(id, old, new)`、`on_title_shown` 和 `on_quitting`。这些事件在 `RPG` 上也有对应信号。`RPG.extension("id")` 取扩展的入口脚本。
- **`settings_schema`**：表单字段（用数据库的表单类型）。*工具 > 扩展* 会为所选扩展显示表单，并保存在 `rpg/extensions.json`；游戏里用 `RPG.extension_setting("id", "key")` 读取。
- **`save_sections`**：`[{namespace, version}]`，随存档一起保存和迁移。在入口脚本里用 `section()`，或用 `save_section` / `load_section` / `migrate_section`。新游戏会清空它们。
- **`menu_entries`**：`[{id, label, icon?, after?, show_if? / show_switch? / show_method?, enable_if? / enable_switch? / enable_method?, common_event | scene | method, needs_actor?}]`。`project.json` 里的 `"menu"` 块 `{order, hidden, entries, skip_single_actor}` 也能重排或隐藏内置项。
- **`options`**：选项画面上的行，`[{key, kind: bool|choice|slider, label, default, ...}]`，保存在选项文件里；用 `RPG.option("id", "key")` 读取。
- **文本代码**：`RPG.register_text_code("XY", handler)` 对应 `\XY[arg]`，`register_text_tag("name", handler)` 对应 `<name>` 和 `</name>`，`register_text_preprocessor(fn)`。处理函数可以插入文字、添加 BBCode 格式，或返回一个 `action`，在打字机到达该位置时触发。对话框还会发出 `RPG.message_opened`、`message_char(char, index, instant)` 和 `message_closed`。
- **`conditions`**：新的条件类型 `[{kind, label, fields, method}]`，用于页条件和条件分支。**`custom_fields`**：在已有记录类型上追加数据库字段，与工程自己的字段合并。
- **地图图层**：`RPG.map_overlay_layer("map" | "screen" | "hud")` 和 `RPG.attach_to_character("player" | "follower:N" | event_id, node)`。

**运行场景（Run Scene）。** 任何带 `start(args, context)`、并能发出 `finished(result)` 或 `cancelled(reason)` 的场景，都可以在事件里用 *运行场景* 启动。

- 结果可以存进变量。
- 例子：[`scenes/fishing/`](scenes/fishing/) 里的钓鱼小游戏。
- 默认战斗用的是同一套契约，所以自定义战斗只是另一个场景，在 *数据库 > 系统 > 默认战斗场景* 里指定（也可按地图在地图属性里指定）。
- 默认战斗在 *数据库 > 系统* 里有两个独立设置；敌群可以覆盖这两项，地图的 `battle_view` / `battle_system` 属性（在其 JSON 里设置）和战斗参数也可以：
  - **战斗视图：**横版（2000 / VX Ace）或侧视（2003 / MV：敌人在左，我方在右并带动态战斗图）。每个角色的 *侧视战斗图* 可以是 MV 的 `sv_actors` 图集，也可以是素材包 `BattleCharSet` 文件夹里的 2003 BattleCharSet；都没有时，用角色的行走图朝左站立。
  - **战斗系统：**回合制；ATB（2003 / MZ 的时间进度，*等待* 或 *即时*）；或 CTB（屏幕上显示接下来的行动顺序）。在 ATB 和 CTB 下，敌群页和敌人“回合”条件所说的一回合，指每个战斗者都行动过一次。默认：横版视图、回合制。

**替换默认画面。** 标题、菜单、商店、存档、名字输入、游戏结束、选项、调试和战斗画面都是 `addons/rpg/runtime/ui/` 下的脚本。可以在 `rpg/project.json` 的 `"scenes"` 里覆写任意一个。

**规则系统。** 能力值、公式和战斗算法都来自 `rpg/rules/<name>/rules.json`，外加可选的 `rules.gd`。

- 公式使用一个小型的安全表达式语言（`RPGFormula`）：不能执行任意代码。
- `classic` 是默认值。`osr_example` 演示了一套老派的 d20 系统。
- ATB 和 CTB 的进度条按 `atb_speed` 填充：rules.json 里的 `"atb": {"speed": 公式}`，否则用敏捷能力值（`agi`，没有的话用 `spd`/`dex`）。
- 战斗场景会声明它需要的能力（`const CAPABILITIES := [...]`），扩展则在 `requires_capabilities` 里同样声明。试玩和导出检查会把它们与规则系统提供的能力对比。

架构、数据结构和内部契约见 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

## 插件

工具包把插件放在 `addons/rpg/extensions/`，它们都建立在扩展钩子之上。每个插件在工程于 *工具 > 扩展* 里启用之前都是**关闭**的（勾选后按 *应用*），设置也在那里编辑。用导出标签页的 *剔除未使用素材*（默认）构建时，工程没用的插件不会被带上。细节、设置和命令见 [`addons/rpg/extensions/README.md`](addons/rpg/extensions/README.md)。

| 插件 | 它带来什么 |
| --- | --- |
| `menu_plus` 菜单与选项增强 | 主菜单顺序、隐藏命令和额外菜单项（公共事件或场景）；单人队伍跳过选择角色；额外选项行；*更改菜单项* 命令 |
| `message_plus` 文本代码增强 | 自动换行（`<wordwrap>`、`<nowrap>`、`<br>`）、`\{` `\}` `\FS[n]` 字号、`<b>` `<i>`、关键字自动上色、`\M[name]` 宏、名字框位置；*更改文本样式* |
| `letter_sounds` 逐字音效 | 文字逐字显示时的提示音，音高和音量有浮动，可设不发声的字符、每个角色各自的音效、`\LS[...]` 代码、一个选项行和 *更改逐字音效* |
| `gab` 旁白条 | 不会打断玩家的淡出短句，可排队，战斗中也能显示；*显示旁白*、*清空旁白*、*等待旁白* |
| `save_plus` 存档与自动存档增强 | 传送后、战斗后或打开菜单时自动存档；*自动存档* 选项；“已自动存档”提示；存档位数量；*设置存档说明*、*请求自动存档*、*更改自动存档* |
| `enemy_gauges` 敌人血条与伤害数字 | 敌人下方的血条（始终、被瞄准时，或该种敌人被击败过之后；首领可隐藏），颜色和数字；暴击、未命中和回复的弹出数字 |
| `victory_aftermath` 战斗结算 | 一页结算画面（每个角色的经验条逐条填充、金币、物品），然后每个角色一页升级画面，显示能力变化、新技能和一句台词 |
| `party_formation` 队伍编成 | 战斗成员与待命成员，一个 *队列* 画面（菜单与命令），锁定与必需成员，战斗成员数量；*打开队列*、*更改编成成员*、*更改战斗成员* |
| `bestiary` 敌人图鉴 | 菜单里的一本敌人图册：分类、完成度、图片、能力值、弱点、掉落和设定文本，未见/未击败前做遮蔽；*打开敌人图鉴*、*揭示敌人* |
| `quests` 任务日志 | 把任务做成数据库记录（目标、奖励、图标）；菜单里的 *任务* 日志（进行中、已完成、已失败）；地图上的追踪条和任务变化提示；*任务* 条件；*设置任务状态*、*设置目标状态*、*追踪任务*、*打开任务日志* |
| `lighting` 光照与昼夜 | 暗色地图（在地图属性或命令里设置），事件上的光源、玩家周围的光和手电筒；一个按小时给室外地图染色的游戏时钟、屏幕上的钟表，以及 *昼夜* 条件；*设置黑暗度*、*设置玩家光源*、*设置事件光源*、*设置昼夜时间*、*推进时间*、*暂停时间* |
| `crafting` 物品制作 | 在物品、武器和防具上写配方；一个 *制作* 画面（菜单项与 *打开制作*，可指定全部或部分分类），显示持有/需要数量、制作数量，以及在材料见过之前遮蔽的配方 |

战斗类插件使用战斗钩子（`RPG.battle_hook`、每个战斗者的节点、可替换的胜利步骤、战斗成员过滤器），说明见 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) 的「战斗钩子」一节。

显示选项也可以用开关隐藏或置灰某个选项（核心命令自带，不需要插件）。

## 测试

```bash
bash tools/t.sh
```

```bash
bash tools/t.sh sample_project
```

第一条命令跑全部套件，第二条只跑单个套件。也可以直接调用 Godot：

```bash
godot --headless --path . --script res://tests/run_tests.gd -- --suite=interpreter
```

共有 62 个套件、1048 个测试：

| 套件 | 覆盖内容 |
| --- | --- |
| `interpreter` | 调度、取消、调用深度、门的示例和接触触发 |
| `save` | 存读档、迁移、事件进行中拒绝存档 |
| `import` | 2000/2003 ChipSet 解码与自动图块样式（对照夹具）；从真实 RTP 导入 RPG Maker 文件夹的发现（水面行、调色板透明、JPG、XP/VX/MV 窗口皮肤、被跳过的文件夹、游戏结束、图块集 ID） |
| `formula`, `rules` | 安全公式，以及经典与 OSR 规则系统 |
| `battle_core` | 行动顺序、AI、奖励和战斗事件；逃跑效果作用在队员（独自逃跑则结束战斗）和敌人（逃走且无奖励）上；MV/MZ 范围——随机 N 个敌人（每次重抽各命中一次）、（死亡或存活）队友范围、全体；MV 发动字段——速度参与行动顺序摇点、重复 1-9 次（随机范围每重复一次重新选目标，已死目标保留剩余重复）、TP 获得每次使用只结算一次 |
| `battle_styles` | 横版与侧视、回合 / ATB / CTB：默认值、侧视站位、战斗图取值链（MV 图集、2003 BattleCharSet、行走图）、动作、ATB 填充顺序、等待与即时、敌群页的回合计数、先制与偷袭（遇敌摇点、战斗处理）、逃跑、跳过回合、间距与混合来源的高度、各种组合下的自动战斗 |
| `party_abilities` | VX Ace / MV 的队伍能力，即任一成员携带、对整队生效的特性：地图上的遇敌减半与不遇敌，遇敌摇点里的取消偷袭与提高先制，奖励里的金钱双倍与掉落双倍 |
| `extension_hooks` | 扩展钩子：入口脚本与游戏信号、设置、存档段、菜单与选项项、文本代码、条件类型、自定义字段、地图叠加层与挂在角色上的节点 |
| `plugins_wave1` | 工具包插件：菜单与选项增强、文本代码增强、逐字音效、旁白条、存档与自动存档增强（默认关闭的存档） |
| `plugins_wave2` | 工具包插件：任务日志与追踪、光照与昼夜、物品制作；插件的数据库记录类型和地图/事件页插件字段 |
| `plugins_battle` | 战斗钩子（确定性、行动/伤害/胜利钩子、战斗者节点、成员过滤），以及敌人血条、战斗结算、队伍编成和敌人图鉴插件在每种战斗视图与系统下的表现 |
| `map_editor` | 绘制、撤销（跨地图切换也有效）、带橡皮的填充、手绘阴影保留、地图扩大、事件 ID 稳定、地图文件不内嵌 TileSet |
| `editor_data` | 快速事件、校验器、表单、命令列表、数据库与 JSON 往返；RPG 与数据库标签页不会互相覆盖；删除的事件不会复活 |
| `ui_screens` | 每个默认画面，以及自动战斗 |
| `tools` | 事件搜索、资源、扩展、新建命令、能力检查、规则系统切换、导出阻止、新建工程、写入恢复 |
| `profiles` | XP、VX/Ace 和 MV/MZ 图块表、自动图块布局、角色与头像表，对照黄金夹具 |
| `tile_settings` | 图块集通行度与标记覆写：往返、重建、重置、复制、对话框 |
| `runtime_regressions` | 运行时复查发现的边界情况：并行事件传送玩家、传送与读档失败、重置后的淡入淡出、淡出传送后的独立开关、跨存档的“清除事件”、读档后的图片与 BGS |
| `commands_maker` | 为教程补充的 RPG Maker 命令：显示动画、更改角色外观/名字/等级/经验/技能/装备/职业、透明状态、战斗音乐、图块集、远景、战斗背景、获取位置信息、停止 SE、窗口皮肤 |
| `vehicles` | 小船、大船和飞空艇：上船、水域规则、降落、乘载具跨存读档 |
| `rules_vx_ace` | VX Ace 风格规则：能力值曲线、伤害公式、命中/闪避/暴击、TP、特性、获得 TP 效果 |
| `states_walking` | 步行中的状态：N 步后解除（乘载具不算）、每 20 步的滑坡伤害与再生、2000 风格的每 N 步变化、1 点 HP 下限与开启“滑坡伤害致战斗不能”后的游戏结束、伤害地形、跨存读档的步数计数、数据库字段与检查 |
| `database_ui` | 数据库表单：载具、条件、操作数模式、图块选择器、职业曲线、自动命名、没有 rpg 文件夹的工程、制作视图释放；编辑器质量复查的修复：创建后重新载入、Ctrl+S、分标签页问题检查、类型下拉、阻止重命名、朴素的初始值、货币提示、标题图与初始朝向 |
| `event_editor` | 事件编辑器与快速事件里的质量复查修复：VX/MV 工程中的初始音效、稳定的表单布局、未提交的新事件、从 1 开始的 JSON 行号、可读的事件搜索、对话框为地图拾取让位、角色帧预览、新的条件分支类型（含运行时支持） |
| `sample_project` | 实际玩一遍示例：开场、钥匙、门、Mira 加入、一场史莱姆战斗、哥布林首领、存读档 |
| `export_gaps` | 对导出游戏做质量复查的发现：鼠标与触摸处处可用（经过真实视口与 UI 缩放）、手柄摇杆/Start/Back、发行版忽略试玩钩子、战斗与读档后音乐续播、OGG 循环标签、数字输入、跳过文本、窗口缩放与全屏、本地存档时间、限幅器、干净退出（卸载时取消路由）、图块集缓存压缩、从菜单运行的公共事件效果 |
| `midi` | MIDI：文件读取（格式 0/1、速度表、running status、SMPTE、CC#111 循环、RMID）、渲染器（时序、音高、包络、延音踏板、弯音、独占音色类、发声上限、不削波、循环点）、导入插件、音色库路径与回退、资源查找中的 MIDI 与混响总线 |
| `qa_playthrough` | 只用键盘对一款 MV RTP 游戏做质量通关时发现的引擎问题：MV 墙顶、大头像、音效、商店对比、战斗不能的 HP、存档位名称、选项代码、单一货币、黑边、事件打开的存档、空名字、标签适配、战斗光标 |

其他检查：

```bash
godot --headless --path . --script res://tools/check_scripts.gd
```

```bash
godot --headless --path . --export-debug "Windows Desktop" build/windows/SampleQuest.exe
```

```bash
build/windows/SampleQuest.console.exe --headless -- --rpg-smoke
```

- `check_scripts.gd` 会编译每个脚本，包括测试不会打开的编辑器脚本。
- 导出预设会排除 `addons/rpg/editor/`、`addons/rpg_database/`、测试、工具和文档。因此导出的游戏本身就证明了运行时在没有编辑器插件的情况下也能工作。
- `--rpg-smoke` 会开一局新游戏、跑起始地图的事件、打印 `RPG_SMOKE OK ...` 并以 0 退出，失败则以 1 退出。在导出的构建里同样可用。
- 编辑器的启动钩子（`--rpg-start=map:x:y`、`--rpg-battle-test=troop` 和 `user://rpg_playtest.json`）只在调试（试玩）构建里有效；发行版导出会忽略它们。

运行器如何处理失败：

- 测试若触发脚本错误即判失败，即使它还没走到断言。
- 测试卡住超过 60 秒即判失败。

辅助脚本：

- `tools/build_sample.gd`：重建示例地图和事件。
- `tools/generate_starter_assets.gd`：重新生成初始素材包。
- `tools/generate_icons.gd`：重新生成初始图标表（`System/IconSet24.png` 和 `IconSet32.png`，每行 16 个、共 192 个图标）和 `assets/starter/icons.json`（序号、名称、分类）；加 `-- --preview` 还会写出 `tools/shots/iconset_preview.png`。
- `tools/screenshot.gd`：运行游戏并保存截图（`--map`、`--battle`、`--script=wait:1,press:rpg_ok,shot:name`）。
- `tools/editor_preview.gd`：把地图编辑器和工具窗口渲染成 PNG（`--tools=Extensions --ext=<id>` 显示某个插件的设置表单）。
- `tools/plugin_shots.gd`：在一次运行中打开工具包插件并截图（`--out=<文件夹>`）。
- `tools/rm_real_import_check.gd`：把你自己的真实 RPG Maker 文件夹（`--folder=...`）导入 `user://rm_real_check`，构建每个图块集并渲染一张contact sheet。它不会往工程里写任何东西。

## 相对于设计规格里程碑的进度

| # | 里程碑 | 状态 |
| --- | --- | --- |
| 1 | 事件核心 | 已完成。带稳定 ID 的 JSON、解释器、调度器、取消、网格移动、94 条内置命令（含 `run_scene`）、标签与跳转、载具，以及 RPG Maker 的角色、地图和画面命令 |
| 2 | 素材导入（2000/2003） | ChipSet、CharSet、FaceSet 和系统图已完成，通行度覆写在重新导入后仍保留。ChipSet 布局依据公开文档加夹具；见 *限制* |
| 3 | 主窗口与地图编辑器 | 已完成。地图树与属性、全部绘制工具、自动图块、4 个图层、区域、阴影、事件模式、叠加显示、试玩 |
| 4 | 事件编辑器 | 已完成。页、表单式命令、选择器、移动路线编辑器、快速事件、`project` 扩展 |
| 5 | 默认系统 | 已完成。带文本代码的对话框、标题、菜单、选项、带迁移的版本化存档、调试界面 |
| 6 | 数据库、经典规则、战斗 | 已完成。数据库标签页、经典规则系统、带战斗事件的横版战斗、战斗测试 |
| 7 | 工具 | 已完成。事件搜索、音效试听、带素材包许可的资源、带“新建命令”的扩展、可跳到修复处的导出检查。导出本身用 Godot 的导出对话框和随附的预设完成 |
| 8 | XP、VX/Ace、MV/MZ 配置 | 已完成，缺口列在各解码文件里：XP 的自动图块与图块集；VX/MV 的 A1–A5 与 B–E（32/48 像素）；XP 与 `$` 角色表；96/144 像素头像；黄金夹具测试。VX/MV 的深海、A1 装饰和透明的 A2 类型（灌木、森林、洞口）画在被隐藏的底层（海面，或已有地面）之上，和 RPG Maker 的分层方式一致。2000/2003 的深水用 ChipSet 的过渡块与浅水圆角衔接。未解码：A2 的桌腿。导入器可以把制作者自己的 RPG Maker 文件夹复制进来。对 MV/MZ 会读取 RPG Maker 的通行度（`data/Tilesets.json`）；对 XP 工程会读取 `Data/Tilesets.rxdata`（图块集名称、自动图块、通行度、优先级、地形标记）；XP 的 RTP 没有数据库，所以只有在文件名明确时才配对自动图块，其余会报告出来。VX/Ace 的通行度存在不读取的二进制数据库里。已在真实 RPG Maker MV 安装上验证（6 个图块集、503 个文件） |
| 9 | 初始模板 | 已完成，但用了替代素材包。*创建 RPG 工程* 会生成一个初始工程，另外还有一份[制作指南](addons/rpg/docs/MAKER_GUIDE.md)。示例游戏用的是生成的 CC0 素材包，**不是** EasyRPG RTP |
| 10 | 自定义规则系统 | 已完成。规则数据、安全公式、`rules.gd`、能力检查、OSR 示例、一套 **VX Ace 风格** 规则系统（Ace 能力值、TP、伤害公式、特性、队伍能力），以及切换时带备份的迁移预览。旧能力值到新能力值的映射没有自动化：旧值保留，不做换算 |
| 11 | 角色生成器、教程 | 角色生成器未开工。没有新写教程，改为提供一份在 RPG Kit 里跟做官方 RPG Maker VX / VX Ace 教程的指南 |

## 限制与未验证的部分

- **编辑器质量复查。** 编辑器做过一次真机实操（2026-11-10）：一个 agent 通过注入鼠标键盘输入并截图，在真实的窗口化编辑器里照 RPG Maker 教程做了一个小游戏。发现 42 个问题，全部修复并复核，多数配了测试（见本仓库旁的 `editor_qa/EDITOR_GAPS.md`）。在那之前，编辑器界面是靠这些检查的：
  - 自动化测试；
  - 离屏渲染（`tools/editor_preview.gd`）；
  - 一次干净的 `godot --editor --headless` 启动（事后发现，在复查之前它退出时会崩溃）；
  - 真实编辑器里主画面的截图（`RPG_EDITOR_SHOT=<文件夹>`）。

  尚未人工试过：职业、防具、状态、动画、图块集、公共事件和类型这几个标签页；导入；手柄；以及真人的鼠标。
- **ChipSet 布局。** RPG Maker 2000/2003 的 ChipSet 布局是根据公开描述重建的，并为我们自己的图集准备了黄金夹具。第三方真实 ChipSet 可能暴露布局假设；导入器为此保留了逐图块的覆写。
- **不含 RTP。** 不附带任何 RPG Maker RTP。拥有 RPG Maker 的制作者可以导入自己的 RTP 或工程素材（工具 > 资源）。导入器已在官方 2000、2003、XP 和 VX Ace RTP 以及真实 MV 工程上运行过；MZ 还没在真实文件上试过。
- **更大的画面。** VX/Ace 和 MV 风格的工程使用 544×416 或 816×624 的游戏画面。地图会填满它，但菜单、文本和战斗画面是按 320×240 排布后放大适配的。
- **VX Ace 规则。** 未覆盖：更改职业保留等级，而不是每个职业单独的经验总量。降低等级会保留升级过程中获得的能力值。
- **角色战斗图。** 横版视图不绘制角色。侧视视图绘制 *侧视战斗图*（更改角色外观时若给的是侧视图集，则用那张），否则用行走图。单一来源的队伍保持其制作者的尺寸比例（MV 图集会像 MV 敌人那样缩到 320×240 布局）；混合来源的队伍按最高角色的身高绘制。角色按其可见图形留出间距，使前面那位最多遮住后面那位三分之一（场地拥挤时最多 40%，之后整体缩小）。2003 的姿势行是从 2003 RTP 图集里推出来的。武器图（2003 BattleWeapon、MV 武器）不绘制。
- **先制与偷袭。** 随机遇敌用一种简化的 MV 概率来摇：队伍平均敏捷不低于敌群时，先制 5%、偷袭 3%，否则是 3% 和 5%，一次摇点决定。战斗处理有一个 *优势* 选项（默认普通）。队伍能力“提高先制”（首击 ×4）和“取消偷袭”（不会被伏击）会影响它。
- **状态限制。** 状态可以让持有者胡乱攻击：*攻击敌人* 随机选一个敌人（按被瞄准率加权），*攻击任何人* 从双方里选（包括自己），*攻击队友* 选一名队友（永不包括自己），此外还有 *无法使用技能* 和 *无法行动*。当一个战斗者被多个状态限制时，限制最强的那个生效，采用 MV 的排序。混乱的战斗者不会请求命令，怪物则跳过行动列表；日志会写明是哪个状态导致的（“Eric 被混乱驱使！”），没有可攻击对象时该战斗者空过这一回合。示例数据库里自带一个混乱状态。
- **ATB。** Shift 或 Tab（或点击另一个尚未行动的角色的行/图形）可以把命令交给下一个未行动的角色，和 2003 一样。没有“自动”队伍命令。
- **手柄。** 十字键和左摇杆（死区 0.5）移动；A 是确定，B 和 Back 取消，X 奔跑，Start 和 Y 开关菜单（MV 把 Y 映射到菜单）。通过注入事件做过映射与测试，未在实机硬件上验证。
- **鼠标与触摸。** 与 RPG Maker MV/MZ 一致：悬停移动菜单光标，点选中的项等于确定，右键是取消，滚轮滚动；点击推进文本；点地图会走到那里，点玩家旁边的事件会与其对话。可以用工程设置 `rpg/input/mouse = false` 或系统的 `"mouse_input": false` 关掉。
- **窗口。** 游戏保持宽高比适配窗口（选项 > 缩放 *像素* 会保持整数倍），Alt+Enter、F4 或选项 > 全屏可切到全屏。
- **两个标签页，一个工程。** RPG 和数据库标签页各保存一份工程数据。显示时会重新读取已改动的文件，保存时会与磁盘上的内容合并：新增的开关与变量，以及系统标签页改过的字段。若某标签页有未保存的改动，而另一个标签页保存了同一个文件，它会给出提示，由你用“重新载入”决定；它不会逐字段合并。
- **切换规则系统。** 切换会备份旧数据、预览改动并补上缺失的能力值，但不会换算旧的能力值；它们按原样保留。
- **战斗动画。** 动画来自动画记录（图集、闪烁、音效），或来自内置的程序化效果（斩击、火、冰、雷、治疗、打击）。没有动画时间轴编辑器。
- **导出。** 导出标签页会跑检查并在有错误时阻止。构建本身用 Godot 的导出对话框或 `--export-debug`，配合随附的预设完成。
- **未实现。** 角色生成器（里程碑 11）。
- **MIDI。** 导入时用 General MIDI 音色库渲染一次；没有实时合成器。合唱、滤波器和音色库的 LFO 不渲染，声像按音符应用。改音高也会改速度（与 RPG Maker 的 MIDI tempo 不同）。结果取决于音色库；渲染结果是通过测量（时序、音高、电平、间隙）检查的，仍需真人听一遍。
- **退出警告。** 无头运行时 Godot 退出会打印内存泄漏警告（“resources still in use”）。它们来自引擎层的拆卸过程，不影响结果。

## 许可

代码：MIT（`LICENSE`）。`assets/starter/` 下生成的初始美术、图标与音效：CC0（`LICENSE-ASSETS.md`）。不包含任何 RPG Maker 文件。
