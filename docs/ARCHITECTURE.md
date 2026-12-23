# RPG Kit：架构与内部契约

这是 `Godot as RPG Maker Design Spec.md`（修订 1.2）所描述插件的实现地图。行为以该规格为准；本文件固定代码实际使用的具体名称、路径与数据形状，好让各部分保持一致。

Godot 基线：**4.5**（早期版本用 4.5.1 测试；当前项目已用 4.8 验证）。语言：仅 GDScript。缩进用制表符。

## 本地化契约

`addons/rpg/core/rpg_i18n.gd` 负责翻译编辑器/运行时的界面文字。英文源串的原文是键，每种语言一份表（`addons/rpg/i18n/<locale>.json`）；缺失的键回退到源串，源语言（`en`）没有表、原样返回。`addons/rpg/i18n/locales.json` 是语言注册表：语言代码、显示名、表路径、摘要分隔符和默认语言。`T()` 翻译字面量，`TF()` 翻译格式模板（占位符必须一致），`TS()` 翻译指令摘要（整串、`"标签: 值"` 头部，或某条句式规则）。`TM()` 翻译**已经填好值**的消息：先精确查键，未命中则把表里带占位符的行当模板做正则匹配，把捕获到的值填回译文（带缓存）。校验器的 `problem()` 和 `RPGResult.error()` 用它，所以 `problem(...)` 的消息和提示、`RPGResult.error(...)` 的字面量都必须作为整行放进表里——在调用点再手工拼中文没有意义。游戏内术语存放在 `rpg/database/terms.json`，**不**由这些表翻译。

翻译的权威来源是 `addons/rpg/i18n/ui_text.tsv`：第一列 `source`，其后每列一个语言代码；`tools/build_i18n.gd` 按 TSV 顺序为每个语言列生成一份 JSON，`tools/check_i18n.gd` 校验占位符一致性、每份表与对应 TSV 列的同步、注册表与 TSV 列的一致性、绕过 `T()` 的界面字面量，以及 `problem()` / `RPGResult.error()` 的字面量消息是否入表。TSV 按表格软件的惯例用 `"` 包裹含引号的单元格（内部引号写成 `""`），换行仍以 `\n` 存储，一个条目只占一行；`tools/build_i18n.gd` 与检查器都按这个规则读取，所以手写新行时要么用表格软件，要么照现有行的引号写法。`TS()` 的句式规则是数据，放在 `addons/rpg/i18n/summary_rules.json`（`timer` / `summary`），首次使用时编译为 `RegEx`；新增一条指令摘要不需要动 GDScript。这两个工具都不在测试运行范围内。

编辑器界面语言跟随 Godot 自己的界面语言设置（`interface/editor/editor_language`），由 `RPGI18n.for_editor()` 映射到注册表：有对应的表就用它，没有（比如日语、法语编辑器）显示英文源串；读不到（无头运行）时才回退到 `rpg/project.json` 的 `fallback_locale`，再回退注册表默认。所以工具包没有自己的界面语言设置，也不用为每个工程单独配。

`rpg/project.json` 的 `fallback_locale` 只留下一个作用：运行时 `RPGI18n.T()` 拿它当兜底语言（命令错误消息、扩展 UI 标签这类不来自术语表的文字）；`RPGI18n.project_fallback()` 读它，也认旧名字 `ui_locale`（旧工程不用改文件）。玩家在游戏里看到的固定文字——菜单、战斗指令、属性名、商店、存读档、选项——都从 `rpg/database/terms.json` 读（`term(id, "English fallback")`），属于内容，跟它无关。新建工程对话框选的语言写进 `fallback_locale`，同时决定示例数据库和第一张地图的语言（模板目录是英文数据 + `locales/<code>/` 差量，生成时把所选语言合并进工程自己的文件）。`tests/run_tests.gd` 固定为 `en`。快捷事件模板保留其英文源文本：`RPGQuickEvents.compile()` 在填充占位符之前会把文本/名称字段过一遍 `T()`，所以标签和它创建出来的事件都跟随界面语言。

游戏内容没有语言设置：`rpg/**/*.json` 里的字面文本就是游戏里显示的内容，`RPGProjectData` 直接读这些文件，没有覆盖层、没有运行时切换。新建工程时按对话框所选语言生成一次——`RPGProjectTemplate._write_in_locale()` 把模板的 `locales/<code>/` 差量按 key/按 `id` 合并进工程自己的文件（模板目录本身是英文数据 + 中文差量），生成出来的工程没有 `locales/` 目录。示例工程当前用中文书写，`rpg/locales/en/` 保留了一份英文稿作为以后做英文版的素材，但没有任何代码读取它：改它不会影响游戏，游戏始终显示文件里的中文。

编辑器直接编辑这些文件：`RPGProjectData.base_file(rel)` 返回磁盘上原文并缓存，数据库、开关变量、公共事件和地图（`map_props_base()`、`map_events_base()`、`map_index_base()`）都从这里读和写，保存后经 `adopt_base_file()` 把同一份 Dictionary 交回，运行时视图随之刷新。编辑器和游戏读的是同一处文本，所以引用选择器里的名字和正在编辑的记录总是一致。

数据库界面没有翻译模式，也不存在“某种语言只保存差量”的编辑层：所有 tab 都读写同一份文件。曾经做过一版按语言编辑译文的模式（`edit_locale` + `save_overlay()`），问题是一个数值或引用要在两处维护，切换语言后再改一遍，所以整块移除；后来连内容覆盖层和运行时切换也去掉了。要换内容语言就直接改文件，或从 `rpg/locales/en/` 那份英文稿重新生成一套。

数据库记录的 ID（`hero`、`potion`、`slime`、术语 id、指令键、路径）是事件、存档和测试使用的稳定引用。本地化只改显示字段（`name`、`text`）；改动 ID 需要迁移每一处引用。

## 目录结构

```
project.godot                     示例项目（插件就地开发）
addons/rpg/
  plugin.cfg, plugin.gd           EditorPlugin 入口（仅编辑器）
  core/                           编辑器与运行时共用；绝不能触碰 EditorInterface/EditorPlugin
	rpg_json.gd        RPGJson        解析/规范化/稳定序列化/原子写入
	rpg_ids.gd         RPGIds         ID 规则（小写 ascii、数字、_，以字母开头）
	rpg_project_data.gd RPGProjectData 把 rpg/ 下所有文件载入各注册表
	rpg_validator.gd   RPGValidator   结构与引用检查 -> RPGProblem 列表
	rpg_formula.gd     RPGFormula     受限公式语言（解析器 + 求值器）
	rpg_random.gd      RPGRandom      状态可保存的带种子 RNG
	rpg_quick_events.gd RPGQuickEvents 模板编译器
	profiles/          配置描述文件（JSON）+ RPGProfile 加载器
  import/                         素材导入（纯代码，编辑器工具与运行时都可用）
	rpg_chipset_2k.gd  RPGChipset2k   RM2000/2003 ChipSet 解码器（自动图块、动画、下层/上层）
	rpg_tileset_builder.gd RPGTilesetBuilder  由解码后的图集 + 覆盖项构建 Godot TileSet
	rpg_autotile.gd    RPGAutotile    邻接掩码、47/48 变体选择、绘制辅助
	rpg_charset.gd     RPGCharset     CharSet/FaceSet 帧矩形
	rpg_windowskin.gd  RPGWindowSkin  系统图形 -> Theme
  runtime/                        游戏本体；只读取导出后的文件
	rpg_service.gd     （自动加载 "RPG"，无 class_name）
	rpg_game_state.gd  RPGGameState   开关、变量、独立开关、队伍、物品、金钱
	rpg_battler.gd     RPGBattler     角色/敌人运行时数据
	rpg_command.gd     RPGCommand     所有指令（内置与自定义）的基类
	rpg_context.gd     RPGContext     交给指令的受限 API
	rpg_result.gd      RPGResult      带类型的指令结果
	rpg_cancel_token.gd RPGCancelToken
	rpg_interpreter.gd RPGInterpreter 生命周期、调用栈、预算
	rpg_scheduler.gd   RPGScheduler   主队列 + 并行解释器
	rpg_command_registry.gd RPGCommandRegistry  manifest -> 描述符与指令对象
	rpg_extension_host.gd RPGExtensionHost  运行已启用的扩展（入口脚本、钩子）
	rpg_extension.gd   RPGExtension   扩展入口脚本的可选基类
	rpg_map.gd         RPGMap         地图场景根脚本
	rpg_character.gd   RPGCharacter   网格移动（玩家、事件、跟随者）
	rpg_event.gd       RPGEvent       地图事件节点（事件页、触发）
	rpg_player.gd      RPGPlayer
	rpg_movement.gd    RPGMovement    通行性、占用、预留
	rpg_save_service.gd RPGSaveService
	commands/          内置指令，列在 commands/manifest.json 中
	ui/                默认系统（对话框、标题、菜单、商店、战斗……）
	rules/classic/     Classic（XP 风格）规则系统
  extensions/                     自带插件（menu_plus、message_plus、letter_sounds、gab、
								  save_plus、enemy_gauges、victory_aftermath、party_formation、
								  bestiary）；在项目列出它们之前处于关闭状态
  editor/                         仅编辑器使用的界面（主屏幕、停靠面板、对话框）
rpg/                              项目数据（见规格中的 "Project layout"）
	rpg/locales/en/                  示例工程保留的英文稿素材；没有代码读取，只作以后做英文版时的参考
assets/                           素材包（每个都有 pack.json）
extensions/project/               自动生成的项目扩展
scenes/                           自定义场景（run_scene、战斗）
tests/                            无界面测试运行器与套件
tools/                            无界面构建脚本（示例项目生成器等）
```

## 以无界面模式运行 Godot

```
GODOT="path/to/Godot_v4.8-stable_win64_console.exe"   # 或把路径写进 tools/godot_path.local 供 tools/t.sh 使用
"$GODOT" --headless --path . --import          # 添加带 class_name 的脚本后刷新类缓存
"$GODOT" --headless --path . --script res://tests/run_tests.gd   # 全部套件
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- --suite=formula
```

测试套件位于 `tests/suites/test_*.gd`，继承 `res://tests/rpg_test_case.gd`，并定义
`func test_*()` 方法（可以是协程）。使用 `assert_eq(a, b, msg)`、`assert_true(c, msg)`、
`assert_false`、`assert_ne`。运行器为每个测试打印 PASS/FAIL，失败时以非零码退出。

## 数据形状（规范）

所有顶层 JSON 文件都带 `"schema_version": 1`。ID 匹配 `^[a-z][a-z0-9_]*$`。
整数在载入时会规范化为 `int`（`RPGJson.parse_file`）。

* `rpg/project.json`：`{schema_version, project_id, name, profile_ref, rules, extensions: ["project"], scenes: {title, message_box, menu, shop, save, battle, name_input, game_over, options}}`
* `rpg/profile.json`：`{schema_version, profile: "rm2k", tile_size: 16}`
* `rpg/state.json`：`{schema_version, switches: [{id, label, folder, description}], variables: [{id, type: "int"|"float"|"bool"|"string", default, label, folder, description}]}`
* `rpg/map_index.json`：`{schema_version, maps: [{id, name, parent, order, scene, properties, events}], favourites: []}`
* `rpg/maps/<id>.map.json`：`{schema_version, id, display_name, tileset, width, height, scroll: "none"|"loop_v"|"loop_h"|"loop_both", music, bgs, battle_background, disable_dash, parallax, encounters: {steps, groups: [{troop, weight, regions: []}]}, notes, custom, image_map?}`（`image_map` 仅图片地图使用，见下文）
* `rpg/maps/<id>.events.json`：与规格中的规范示例一致。
* `rpg/common_events.json`：`{schema_version, common_events: [{id, name, trigger: "none"|"autorun"|"parallel", switch, commands}]}`
* `rpg/database/<type>.json`：`{schema_version, records: [ {id, name, notes, custom: {}, ...} ]}`
  类型：actors、classes、skills、items、weapons、armors、enemies、troops、states、animations、tilesets、types、terms。
  `rpg/database/system.json`：`{schema_version, system: {...}}`。
* 图块集记录：`{id, name, profile: "rm2k", sheet: "res://assets/<pack>/ChipSet/<file>.png"}`；
  用户覆盖项在 `rpg/tileset_overrides/<tileset_id>.json`：`{schema_version, tiles: {"<tile_key>": {passage, flags, terrain}}}`。

条件：`{kind: "switch", id, value?: true}`、`{kind: "variable", id, op, value}`（value 可以是
`{"variable": id}`）、`{kind: "self_switch", id: "A".."D", value?: true}`、`{kind: "item", id, count?: 1}`、
`{kind: "actor", id}`、`{kind: "gold", op, value}`。运算符：`==`（也接受 `=`）、`!=`、`<`、`<=`、`>`、`>=`。

指令：`{type, ...fields}`；可选的 `"skip": true` 会关闭某一行（切换跳过）。
分支以嵌套列表表示：`if.then/else`、`loop.commands`、`show_choices.choices[].then`、`show_choices.cancel`。

## TileSet 契约（由 import/ 生成，运行时与编辑器读取）

地图场景（`rpg/maps/<id>.tscn`）的根是一个 `Node2D`，脚本为 `res://addons/rpg/runtime/rpg_map.gd`，
并带 `@export var map_id: String`。它的图块子节点是名为
`Layer1`、`Layer2`、`Layer3`、`Layer4` 的 `TileMapLayer`（2000/2003 配置使用 Layer1 = 下层、Layer2 = 上层），
外加 `Regions` 与 `Shadows`。地图还可以有 `Layer1Base`，绘制在 `Layer1` 之下：它承载 VX/MV 叠加型自动图块的隐藏底层（深海下面的海、灌木下面的地面），由 `RPGAutotile` 在 `Layer1` 上绘制时写入，且不属于 `RPGMap.tile_layers`（通行性读取的是可见图层）。2000/2003 的 TileSet 有一个 source 4，存放深浅水的混合块；绘制时会把水格切换到它（TileSet 元数据 `rpg_autotile_blend`）。生成的 TileSet 带有以下**自定义数据层**：

**场景里不存 TileSet。** 图块集的 TileSet 由 `RPGMap.assign_tilesets()` 在载入时生成，是缓存，所以 `RPGMapFiles.save_scene()`
在 `pack()` 前先把每个图层的 `tile_set` 置空——插件保存的场景因此只有格子数据。用 Godot 编辑器自己的 *保存*
（Ctrl+S / Save All Scenes，或引擎升级时对工程的一次性重存）则会把这个无路径的 TileSet 连同它的 `Image`
一起序列化进 `.tscn`，文件会大出 20～70 倍，且载入后 `assign_tilesets()` 因为 `tile_set != null` 不再重新生成。
出现这种情况用 *工具 > 维护 > 清理地图场景*（`RPGMapFiles.strip_project_scenes()`）修：重写工程地图与示例地图，
格子保留、TileSet 去掉。这不是某个引擎版本的新行为，4.7 一样会这样保存。

| 名称 | 类型 | 含义 |
| --- | --- | --- |
| `passage` | int | 可通行方向的位掩码：1 下、2 左、4 右、8 上（15 = 全通，0 = 墙） |
| `flags` | int | 1 灌木、2 柜台、4 梯子、8 伤害地面、16 星标（绘制在角色之上，但不参与通行）、32 墙（自动投射阴影） |
| `terrain` | int | 地形标签 |
| `autotile` | int | 自动图块组索引，普通图块为 -1 |
| `tile_key` | String | 供覆盖项使用的稳定键，例如 `water_a`、`terrain_3`、`lower_17`、`upper_5`、`anim_1` |

通行判定（运行时 `RPGMovement`）：自上而下遍历图块图层，跳过空格子以及 `flags` 含*星标*的格子；
第一个剩下的格子由它的 `passage` 决定；若所有图层都为空，则该格阻挡。

区域图层：生成的 TileSet（`RPGTilesetBuilder.region_tileset()`），图集坐标 `(n % 16, n / 16)`
即区域 `n`（1..255）。阴影图层：一个 16 格的 TileSet，图集 x = 四分之一掩码（1 左上、2 右上、4 左下、8 右下）。

## 图片地图（core/rpg_image_map.gd）

图片地图就是普通地图（同样三个文件、同样一条索引记录），外观来自一张按像素对齐的图片。普通图块地图没有下列任何数据，行为与以前完全一致。

- **属性**：`<id>.map.json` 增加 `"image_map": {"version": 1, "base": "res://…png",
  "foreground": "res://…png" | null, "new_cells": "blocked" | "walkable"}`。路径是项目路径，
  通常是 `assets/<pack>/MapImage/`（素材类型 `map_image`）。`width`/`height` 必须等于底图尺寸
  除以项目图块尺寸（`profile.json` 的 `tile_size`）。
- **导航**：`<id>.tscn` 中一个名为 `Navigation` 的 `TileMapLayer`（像 `Regions` 一样保存，TileSet
  在载入时由 `RPGImageMap.navigation_tileset` 生成）。格子的图块是图集 `(bits, 0)`，其中 bits 是
  通行位（1 下、2 左、4 右、8 上；15 可通行，0 阻挡）；空格即阻挡。游戏里隐藏；编辑器以叠加层
  （形状加颜色）绘制它。
- **通行性**（`RPGMovement.passage`）：地图存在 Navigation 层时，取该格的 bits 与最上层可见非星标
  图块的 passage 按位与（没有图块时为 15）。标记、地形、事件、载具与预留的表现与图块地图相同。
- **绘制**（`RPGMap.setup_images`，在 `assign_tilesets` 中调用，因此编辑器与游戏共用）：
  `ImageBase` Sprite2D 位于 (0, 0)、z 为 -1，在所有图块图层之下；`ImageForeground` 位于 z 5，
  在星标图块（z 3）、角色（z 2）和“上方”事件（z 4）之上，并在树中位于 `Events` 之前，好让
  飞行中的飞艇（z 5）保持在最上层。最近邻过滤、不重复、不保存（无 owner）。缩放为
  `地图图块尺寸 / 项目图块尺寸`（除非在 48 px 项目里使用 16 px 图块集，否则为 1；相机缩放会把它
  恢复到 1:1）。
- **检查**（`RPGImageMap.check_images`、`RPGValidator.image_map_problems`）：可读、非空、两边都是
  图块尺寸的整数倍、没有一边超过 `max_size`（默认 8192，超过 4096 给出警告；`project.json` 的
  `"image_maps": {"max_size", "warn_size"}`，但绝不超过 Godot 的 16384）、前景图尺寸一致、地图尺寸
  等于图片的格数。错误会阻塞试玩与导出。
- **编辑器**：新建地图 > *图片地图*（`RPGMapFiles.create_image_map`）、导航模式
  （Shift+F7，调色板 N 页）、*叠加显示 > 导航*、*前景：显示 / 变暗 / 隐藏*（仅编辑器）。
  换成另一尺寸的底图会走 `RPGMainScreen.review_image_resize`，它列出更小的地图会丢什么
  （`RPGMapFiles.outside_after_resize`）；确认后按地图属性的方式调整尺寸（不可撤销）、把起始位置
  移进地图内，并让新格子使用地图的 `new_cells` 导航。图片文件按内容哈希监听；同尺寸的外部修改
  在获得焦点时重新载入。图片地图上拒绝“整体平移”。

## 素材配置与解码器

| 配置 | 图块 | 解码器 | 图块集记录 | 图块键 |
| --- | --- | --- | --- | --- |
| `rm2k`（2000/2003） | 16 | `import/rpg_chipset_2k.gd` | `{sheet}`（ChipSet 480×256） | `water_a..c`、`terrain_0..11`、`anim_0..2`、`lower_i`、`upper_i` |
| `xp` | 32 | `import/rpg_tilesheet_xp.gd` | `{sheet, autotiles: [7 paths]}` | `autotile_0..6`、`tile_i` |
| `vx`（VX/Ace）、`mv`（MV/MZ） | 32 / 48 | `import/rpg_tilesheet_vx.gd` | `{sheets: {a1..a5, b..e}}` | 每张图各自的键，见解码器文件头 |

- 所有解码器都输出到同一套通用布局（`RPGTilesetBuilder.new_layout`）。随后由构建器用与上面相同的
  自定义数据层生成 TileSet，因此运行时和编辑器从不需要按配置分支。
- `import/rpg_autotile_layout.gd` 存放四分之一图块表：
  - 2000/2003 的 47 变体表
  - XP 的 3×4 表
  - VX/MV 的地面（2×3）、墙（2×2）与瀑布表
- 对非 rm2k 的 TileSet，`RPGTilesetBuilder.atlas_for_key(key, tile_set)` 必须传入 TileSet；
  生成的 source 列在它的元数据里。图块尺寸在各处都取自 TileSet：地图视图、调色板、运行时地图、
  角色以及消息头像。
- 每个解码器文件的文件头都说明其图集布局与未解码的情况。
- `tests/suites/test_profiles.gd` 里的测试会生成每四分之一格一种颜色的合成图集，并对照手写的
  期望表检查每一个变体。

## 图块设置（通行性覆盖）

`rpg/tileset_overrides/<tileset_id>.json` = `{"schema_version": 1, "tiles": {"<tile_key>": {"passage", "flags", "terrain"}}}`。
`RPGTileSettings`（editor/tileset）负责读写，构建器在应用默认值与 `pack.json` 元数据之后应用它。
等于默认值的条目会被丢弃，但默认值原本是推测出来的图块除外：那里的显式值表示有人审核过。
未知键会被保留。

## 编辑器的安全网

- **原子写入。**`RPGJson.write_atomic` 先写 `X.tmp`，然后把 `X` 改名为 `X.bak`、把 `X.tmp`
  改名为 `X`，再删除 `X.bak`。`RPGJson.recover_interrupted` 处理任何残留。插件在启动时提供恢复选项。
- **外部修改。**`RPGMainScreen.remember_disk` / `check_disk_changes` 在 Godot 重新获得焦点或
  重新扫描文件系统时比较文件的修改时间。
- **能力声明。**`RPGExportCheck.capability_problems` 把战斗场景的 `CAPABILITIES` 与扩展的
  `requires_capabilities` 同规则系统的 `capabilities` 比对。它在试玩和导出之前运行。
- **规则切换。**`RPGRuleMigration.preview` / `apply` 会先写一份备份到 `rpg/.backup/`。

## 主界面页签（RPG / Database）

Godot 4.8 起每个主界面页签是一个独立的 `EditorDock`。`EditorInterface.get_editor_main_screen()`
仍可 `add_child` 注册页签，但它返回的是兼容容器、没有子节点，**按节点名找兄弟页签不再有效**。
两个插件在 `_enter_tree` 里把自己的界面登记到 `editor/rpg_main_screens.gd`（`register` /
`unregister`，放在 `Engine` 元数据里，按 id `"RPG"` / `"Database"` 取），跨页签跳转一律走
`Screens.screen("RPG")` / `Screens.screen("Database")`，并处理它返回 `null` 的情况（配套插件
可能没启用，或已经退出）。切页签仍用 `EditorInterface.set_main_screen_editor(...)`。

页签出现/离开也不能再只靠 `_make_visible`：4.8 显示页签时直接把界面设成可见（但不设回去），
也不再回调插件。所以两个插件另外监听界面本身和它所在 `EditorDock` 的 `visibility_changed`，
用 `screen.is_visible_in_tree()` 判断是否真的在屏幕上，两边统一进 `_tab_changed(on)`（重复的
同值调用直接丢弃）。`_make_visible` 保留给 4.7。制造者视图和"切回本页签时重新读盘"都挂在这条
路径上。

工程设置里有一条是 4.8 必须显式关掉的：`display/window/size/enable_toggle_fullscreen_shortcut`
为 `false`。4.8 默认打开引擎自带的 Alt+Enter 全屏，它和 `rpg_game.gd` 自己处理的 Alt+Enter / F4
（还要把选择写进选项存档）会互相抵消，按下去窗口不动。新建工程由 `RPGNewProject._config` 写入
这一条，`config/features` 也按创建时的引擎版本写（`Engine.get_version_info()`），否则 4.8 打开
新工程还会再提供一次工程升级。

## 运行时指令契约

```gdscript
@tool
extends RPGCommand
static func descriptor() -> Dictionary   # {type, schema_version, category, label, fields: [...]}
func summary(args: Dictionary) -> String
func run(ctx: RPGContext, args: Dictionary) -> RPGResult   # 可以 await
```

字段类型：`int`、`float`、`bool`、`text`、`multiline`、`choice`（`options`）、`ref`（`ref`：开关、
变量、物品、武器、防具、角色、技能、状态、敌人、敌群、地图、事件、common_event、职业）、
`resource`（`res`：charset、faceset、picture、music、sound、scene、battleback、tile）、`location`、
`facing`、`sound`、`condition`、`operand`（数字或 `{variable: id}`）、`list`（`item_fields`）、
`object`（`fields`）、`commands`（嵌套指令列表）、`route`（移动路线）。任何字段都可以带
`show_if: {key, equals}`、`default`、`min`、`max`、`required`、`label`、`help`。

## 扩展钩子

扩展是 `extensions/<id>/manifest.json`（或 `addons/rpg/extensions/<id>/` 中的自带插件，当项目里没有
同名文件夹时使用）。只有列在 `project.json` 的 `"extensions"` 中（且不在 `"disabled_extensions"` 中）
的 ID 才会加载。`RPGCommandRegistry` 读取这些清单（编辑器和游戏都用）；`RPGExtensionHost`
（`RPG` 服务的子节点，`RPG.extensions`）在游戏中运行它们。`RPG.reload_extensions(settings := {})`
会在 `data.project` 变化后重新加载两者（测试、`tools/plugin_shots.gd`）。清单键：

| 键 | 形状 | 接到哪里 |
| --- | --- | --- |
| `commands` | 脚本路径 | 指令选择器与解释器（不变） |
| `entry_scripts` | 脚本路径 | 启动时各创建一个实例；Node 脚本成为宿主的子节点 |
| `settings_schema` | `[field]` 或 `{fields: [field]}`（表单构建器类型） | 工具 > 扩展 中的表单、`rpg/extensions.json`、`RPG.extension_setting(id, key)` |
| `save_sections` | `[{namespace, version}]` 或 `["ns"]` | `RPGSaveService.extension_hooks` |
| `menu_entries` | `[{id, label, icon?, after?, before?, show_*, enable_*, common_event / scene / method, needs_actor?, args?}]` | 默认主菜单 |
| `options` | `[{key, kind: bool/choice/slider, label, default, options?, option_labels?, min?, max?, step?, help?, show_method?}]` | 默认设置画面、`RPG.option(id, key)` |
| `conditions` | `[{kind, label, fields, method, battle?, branch_only?}]` | 条件编辑器、校验器、`RPGGameState.check_condition` |
| `custom_fields` | `{record_type: [field]}`；也可以是 `maps` 与 `event_pages` | 数据库表单（在项目的 `custom_fields` 之后合并）、`RPG.extensions.custom_field(type, id, key)`；地图属性与事件页（“插件字段”，存在它们的 `custom` 里） |
| `database_types` | `[{type, label, ref?, fields}]` | 每种类型一个数据库标签页（`rpg/database/<type>.json`）、`RPG.data` 记录、`ref` 类型的 `ref` 字段、引用检查与改名 |

**入口脚本**（`RPGExtension`，可选基类）：脚本声明了相应成员时，宿主会设置 `rpg`、`extension_id` 和
`manifest`；所有入口脚本就位后调用一次 `_extension_ready()`；之后只要脚本定义了相应方法，就把
`RPG` 服务的生命周期信号作为方法调用转发过去：

| `RPG` 信号 | 入口脚本方法 | 发出者 |
| --- | --- | --- |
| `title_shown()` | `on_title_shown()` | `RPGGame.show_title` |
| `new_game_started()` | `on_new_game()`（在存档区块清空之后） | `RPGGame.new_game`、试玩启动、战斗测试 |
| `game_loaded()` | `on_game_loaded()` | `RPGSaveService.load_data`，在地图就绪之后 |
| `map_left(map_id)` / `map_entered(map_id)` | `on_map_left` / `on_map_entered` | `RPGGame.transfer`（只有确认已切换到新地图后才发 left；entered 在末尾发）。新游戏或读档后的第一次 `map_entered` 期间，`RPGGame.is_first_map()` 为真 |
| `player_stepped(cell, region, terrain)` | `on_player_stepped` | `RPGPlayer._on_step_finished` |
| `menu_opened(menu)` / `menu_closed()` | `on_menu_opened` / `on_menu_closed` | `RPGGame.open_menu` |
| `battle_started(args)` / `battle_ended(outcome, result)` | `on_battle_started` / `on_battle_ended` | 战斗处理指令（`runtime/commands/battle.gd`），围绕战斗场景发出；取消时 outcome 为 `""` |
| `actor_levelled(id, old, new)` | `on_actor_levelled` | `RPG.check_levels()`：在 `actor_changed`、`party_changed` 时以及每场战斗之后 |
| `quitting()` | `on_quitting` | `RPGGame.quit_game` |
| `option_changed(key, value)` | `on_option_changed(key, value)`（自己的行；key 不带前缀） | 设置画面 |
| `message_opened(params)` / `message_char(char, index, instant)` / `message_closed()` | `on_message_*` | `RPGMessageBox`（`params.flags` 存放文本代码的标志） |
| `autosaved(slot, ok, reason)` | `on_autosaved` | `RPGSaveService.autosave` |

`RPG.extension(id)` 返回某个扩展的第一个入口脚本（关闭时为 null），便于战斗代码和其他扩展调用它。

**设置。**`rpg/extensions.json` = `{"schema_version": 1, "settings": {id: {key: value}}}`，
由“工具 > 扩展”写入（`RPGExtensionHost.save_settings`）。缺失的键使用字段的 `default`。

**存档区块。**每个命名空间连同清单里的版本注册到 `RPGSaveService.extension_hooks`。保存时调用入口脚本的
`save_section(ns)`，或由宿主保存它自己的 Dictionary（`RPGExtension.section(ns)`）。读取时调用
`load_section(ns, data)` 或替换宿主的 Dictionary；存档中缺失的区块会得到 `{}`（扩展开启之前做的存档）。
旧版本会走 `migrate_section(ns, data, from_version)`。新游戏会先清空每个区块。

**主菜单。**`RPGExtensionHost.menu_layout(builtins, labels)` 构建
`[{id, label, enabled, builtin, icon, entry, ext}]`：

1. 内置项。
2. 清单的 `menu_entries`，按 `after` / `before` 定位，否则放在 `options` 之前。
3. `project.json` 的 `"menu"` 块：先是 `entries`，然后是 `order`（列出的 ID 提前），最后是 `hidden`。
4. 每个入口脚本的 `adjust_menu(layout, config)`。
5. 可见与启用：`show_switch` / `enable_switch`（开关 ID）、`show_if` / `enable_if`（一个条件，
   `{switch}` 或开关 ID）、`show_method` / `enable_method`（返回 bool 的入口脚本方法）。

`menu_config()` 会合并该块与各入口脚本 `menu_config()` 里的 `skip_single_actor`。
默认菜单（`ui/main_menu.gd`、`menu_items`、`command_ids()`）通过 `RPGExtensionHost.run_menu_entry`
运行非内置项。这些项可以调用 `method(menu)`（或带 `needs_actor` 的 `method(menu, actor)`）、
在菜单之上打开一个场景直到它发出 `closed`、`finished` 或 `cancelled`，或者预留一个公共事件并关闭菜单。
返回 `"close"` 的方法会关闭菜单。

**设置项。**`option_rows()` = 清单 `options` + 入口脚本的 `option_entries()`，每项
`id = "<ext>.<key>"`。默认设置画面把它们放在内置行与 *完成* 之间（超过 10 行可滚动），并把值按同样的 id
保存在 `user://rpg_options.json` 中（`load_options()` 保留所有带点的键）。`RPG.option(ext, key)` 返回
玩家的值或该行的默认值；`RPG.extensions.set_option(id, value)` 从代码设置。

**消息文本。**`RPGText.expand(text, rpg, info)`：

1. 运行 `RPG.text_preprocessors`（每一层嵌套都运行；插入的文本会在 `MAX_DEPTH` 之内再次解析）。
2. 遇到反斜杠时，尝试最长的已注册 `RPG.text_codes` 名称（不区分大小写）。内置的单字符代码
   `V S N P G C I \ . | ! > < $ ^` 不可被替换。
3. 遇到 `<` 时，尝试 `RPG.text_tags`（`<name>`、`<name:arg>`，`</name>` 注册为 `"/name"`）。

处理函数 `(arg, info)` 返回：

- 一个 String，插入并继续解析其中的代码；
- 或一个 Dictionary `{text, codes?, bbcode, bbcode_after, width, action: Callable, wait: seconds, flags}`；
- 或 null。

`info = {rpg, flags, depth, params?}`；`flags` 由整条消息共享，并以 `expand(...).flags` 返回。
`actions` 以 `[{at, call}]` 返回。默认对话框在打字机到达 `at` 时调用每一个（`_reveal_to`），
跳过整页时也会调用。`expand_plain`（选项标签）会展开扩展代码并丢弃所有格式。

**条件与字段。**清单的 `conditions` 通过 `RPGCommandRegistry.condition_kinds()` 到达编辑器
（条件编辑器会把它们连同其 `fields` 加进类型列表）。它们通过静态的
`RPGCommandRegistry.declared_condition_kinds` 到达校验器，每次 `load_all` 都会刷新它：该类型会被接受，
其 `ref` 字段会做引用检查。宿主用 `RPG.register_condition_kind(kind, Callable(cond, where) -> bool)`
在某个入口脚本上绑定 `method`，其中 `where = {map_id, event_id, ctx, state}`。战斗核心不认识的
敌群（战斗）页面条件会交给 `RPGBattleCore.condition_reader`；默认战斗场景把它们传给
`rpg.state.check_condition`，但扩展类型只有在清单条目写了 `"battle": true` 时才会
（否则给出警告，该页面不运行）。`RPGCommandRegistry.merged_custom_fields` 供给数据库界面。
`custom_fields` 还有两个目标：`maps` 会在地图属性中加上“插件字段”
（`RPGMapPropertiesDialog.custom_fields`，存为地图的 `custom`，用 `RPG.data.map_props(id).custom` 读取），
`event_pages` 会把它们加到每个事件页（`RPGEventEditor.page_fields`，存为页面的 `custom`，运行时从
`RPGEvent.page.custom` 读取，因此换页就会切换）。校验器会遍历记录的扩展自定义字段，所以它们的
`ref` 字段也会被检查并跟随改名。

**记录类型**（`database_types`）。`RPGCommandRegistry.database_types()` 列出它们
（`[{type, label, ref, fields, extension}]`；`ref` 默认为去掉末尾 "s" 的类型名）；类型必须是新的合法 ID，
不能是内置类型。每次 `load_all` 都会刷新静态的
`RPGCommandRegistry.declared_database_types`（ref -> 声明）供校验器和 ref 选择器使用。
`RPGProjectData.add_db_types(types)` 会把 `database/<type>.json`（缺失时为空）像内置类型一样载入 `db`，
并在 `reload()` 之后保留；扩展宿主在启动时调用它，数据库界面在载入注册表之后调用（它的标签页排在
公共事件之前，带声明的字段、备注与自定义字段；新建、删除、重命名 ID 与问题列表都像内置标签页那样工作）。
`RPGValidator.db_kinds()` = `DB_KIND` 加上已声明的类型：`ref` 类型的引用
（例如 `{"kind": "ref", "ref": "quest"}`）在该类型的记录载入后检查，而
`rename_id(data, registry, "quest", old, new)` 会像处理物品那样重命名记录与所有引用。

**图层与挂载**（由 `RPGGame` 创建，不由地图创建）：

| 空间 | 节点 | 说明 |
| --- | --- | --- |
| `map` | `RPGGame.world` 中的 `Node2D` "MapOverlay" | 地图坐标，`z_index` 100，在角色之上，随相机移动 |
| `screen` | `CanvasLayer` "ScreenOverlay"，layer 10 | 屏幕空间，位于 UI（layer 20）之下 |
| `hud` | `CanvasLayer` "HudOverlay" 中的 `Control` "Root"（大小＝UI 画布：默认屏幕 320×240，HD 屏幕为视口），layer 21 | 在菜单、消息和战斗场景之上；每帧复制 UI 的等比缩放变换 |

图层在首次使用时创建，并在传送之间保留。`attach_to_character(id, node)` 把 `node` 重新挂到玩家、
`follower:N` 或某个地图事件之下；挂到事件上的节点会随该地图一起消失。

**UI 画布。**`RPGUI.base_size` 是所有界面屏幕的坐标系：默认屏幕按 320×240 写，整体等比缩放到窗口并居中；`rpg/project.json` 写 `"ui_base": "viewport"` 时画布就是视口（`addons/rpg/runtime/ui/godot/` 的 HD 屏幕按 1280×720 写），不再缩放。这个字段是显式的，替换某一个屏幕不会改变画布；没有该字段的老工程若把 `scenes.title` 指向 `ui/godot/`，仍按视口处理。HUD 图层用的也是这个尺寸，扩展按它定位边角。字号和行高来自 `rpg/database/system.json` 的 `system.ui`（`RPGUIConfig`）；只写了 `font_size` 没写 `small_font_size` 时，小字号按 `font_size × 0.7` 推导，因为 HD 画布不再把 7 px 放大。

**自动存档。**`RPGGame.request_autosave(reason)` 会把它标记到下一个安全点；
`RPGSaveService.autosave(reason)` 写入 `autosave_slot()`（= `slot_count()`，`max_slots`，默认 16）。
`autosave_allowed`（一个 Callable）可以否决它，`header_providers` 会为存档的 `"header"` 添加字段
（由 `describe()` 展示），而 `autosave_labelled` 会在没有系统自动存档时把该存档位命名为 "Auto"。

**显示选项**（核心）：选项可以带 `show_switch` / `enable_switch`（表单字段）或
`show_if` / `enable_if`（JSON 条件）。隐藏的选项会被略过。禁用的选项画成灰色并发出提示音
（`open_choices(labels, {disabled: [...]})`）。走的分支仍然是该选项自身的序号。

**战斗 API。**战斗进行期间，`RPG.battle` 是一个 `RPGBattleFacade`
（`runtime/battle/rpg_battle_facade.gd`）；战斗前后为 null。内置战斗指令（敌人出现、敌人变身、
强制行动、强制结束战斗、增减 HP/SP / 状态操作 / 完全恢复的敌人目标、战斗中的队伍成员操作）都经过它，
扩展和自定义指令也可以——不必去碰 `scene.core` 或 `scene.enemy_nodes`。已文档化的方法：
`scene()`、`core()`、`party()`、`enemies()`、`reveal(b)`、`add_enemy(id, position)`、
`transform(member_index, enemy_id, hp_policy := "keep", clear_states := false)`（await）、
`perform(b, action)`（await）、`queue(b, action)`、
`set_gauge(b, value)`、`refresh()`、`message(text, seconds)`（await）、`flash(b, color)`、
`node_of(b)`、`end(result, award := true)`、`refresh_party(temporary := [])`、`valid()`。
它们遵循语义化版本；带 `_` 前缀的任何内容都可能变化。例如，一条召唤增援的自定义指令：

```gdscript
func run(ctx: RPGContext, args: Dictionary) -> RPGResult:
	if ctx.battle == null:
		return RPGResult.error("No battle is running.")
	var b: RPGBattler = ctx.battle.add_enemy(args.get("enemy", "slime"), Vector2(160, 120))
	if b == null:
		return RPGResult.error("Unknown enemy '%s'." % args.get("enemy", ""))
	await ctx.battle.message("%s appears!" % b.name)
	return RPGResult.ok()
```

**战斗钩子。**`RPG.battle_hook(hook, args, mode) -> {args, cancel}` 按加载顺序调用每个入口脚本的
`on_<hook>(...args)`（`RPGExtensionHost.run_hook`），然后用最终参数发出 `RPG` 信号 `hook`。
`mode` 为 `""` 时只是通知；`"value"`：非 null 的返回值会替换最后一个参数供下一个脚本使用；
`"action"`：返回 `{action?, targets?, cancel?}` 会替换行动与目标，`cancel: true` 则就此停止。
信号监听者看到的是最终值（并且仍可原地修改 Dictionary）。

| 钩子（信号 / `on_` 方法） | 模式 | 调用者 |
| --- | --- | --- |
| `battle_scene_ready(scene)` | | `battle_scene.gd` 的 `start()`，舞台构建完成后 |
| `turn_started(battler)` | | `RPGBattleCore`，轮到某战斗者行动时（额外行动也会触发；无法行动的战斗者仍像以前一样跳过） |
| `action_chosen(user, action, targets)` | action | `RPGBattleCore._execute*`：目标确定之后、支付消耗之前。防御、逃跑与等待得到 `[user]` / `[]`。被取消的行动什么都不做、也不显示（`result.cancelled`）；已消耗的物品会被退还（`core.item_refund`）。新行动会像旧行动一样被检查和计费；若没给新目标，则为它解析目标 |
| `damage_calculated(user, target, action, value)` | value | 规则系统的 `damage()`，经由 `RPGRuleSystem.damage_filter`，核心只在应用行动期间设置它：每一次伤害掷骰（不含恢复），在分散度、会心与防御之后。新值会被应用、记入日志并弹出 |
| `state_changed(battler, state_id, added)` | | `RPGBattleCore.report_changes()`：每次行动、状态结算和战斗事件页之后（对比每个战斗者的状态差异，因此敌群页面里的状态操作也会算） |
| `battler_defeated(battler)` | | 同上，当某战斗者变为死亡时（在其死亡状态的 `state_changed` 之后）；复活之后再次触发 |
| `victory(rewards)` | value | `battle_scene.gd` 的 `_victory()`，在给予经验、金钱和物品之前；`RPGBattleCore.award_exp(amount)` 采用改动后的经验值 |

默认战斗场景对入口脚本的查询（不是信号；用 `run_hook(method, args, "value")` 或取第一个非 null 的答案）：

- `battle_members(members: Array) -> Array`：谁上场，从队伍的各个战斗者中挑选（过滤器可链式叠加；空答案被忽略；最多使用 4 个）。
- `victory_scene(info) -> Node`：返回的第一个节点会取代奖励消息。`info` = 奖励 `{exp, gold, items}` 加上 `actors: [{actor, id, name, old_level, new_level, old_exp, new_exp, level_ups, old_stats, new_stats, gains, learned}]`（存活的出战成员；只有当某个脚本提供 `victory_scene` 时才包含数值，因为数值公式可能抽取 RNG）、`battle` 和 `auto`。没有父节点的节点会被加到战斗之上；战斗会等它的 `finished`、`closed` 或 `cancelled` 信号，然后释放它（或用 `rpg.ui.open_scene` 打开时关闭它）。
- `battle_popup(battler, text, style, node) -> Control`：替换伤害弹出；`style` 是 `damage`、`critical`、`miss`、`heal`、`resource_up`、`resource_down` 或 `slip`，`node` 是先前脚本返回的内容。场景会先把节点位置设为该战斗者的弹出处，再加入 `scene.popups`；节点自行播放动画并释放自己。

`scene.battler_node(battler) -> Node2D` 会（只创建一次）生成一个每帧跟随该战斗者的节点，两种视角都适用：
其原点位于 `scene.battler_rect(battler)` 的底部中心，也就是敌人的图像、侧视角色的人物（含踏步）
或正视角色的状态行。它会随战斗者一起隐藏（尚未出现、已崩溃、已逃跑），对正视角色还会随状态窗口淡出。
这些节点位于 `scene.battler_layer`，在窗口之上、目标箭头、弹出与对话框之下。战斗处理在战斗之后仍会调用
`RPG.check_levels()`。

所有钩子都不抽取 RNG，因此在没有开启任何扩展、或处理函数原样返回所收到的内容时，带种子的战斗表现与以前
完全一致（`tests/suites/test_plugins_battle.gd`）。

**共享的敌人记录。**`enemy_gauges` 与 `bestiary` 都声明存档区块
`enemy_records` = `{seen: {enemy_id: battles}, defeated: {enemy_id: count}}`，因此宿主只保留一份
Dictionary 供两者读取（`RPG.extensions.section("enemy_records")`）。只有一个负责写入：bestiary 开启时是它，
否则是 gauges 插件。任一插件都能单独工作，而且用其中一个保存的游戏在开启另一个时也会保留记录。

## 规则系统契约（runtime/rules）

`RPGRuleSystem`（RefCounted）从 `rpg/rules/<name>/rules.json`（外加可选的 `rules.gd`）加载。
方法：`setup(definition, db)`、`stats()`、`resources()`、`capabilities()`、
`new_actor_battler(actor_id, level)`、`new_enemy_battler(enemy_id)`、`effective_stat(b, stat)`、
`max_resource(b, res)`、`hit_check(user, target, action)`、`damage(user, target, action)`、
`apply_action(user, target, action) -> Dictionary`、`exp_for_level(class_id, level)`、
`gain_exp(b, amount) -> Array (level ups)`、`escape_chance(party, enemies)`、
`roll_check(b, check) -> {success, roll, target}`、`evaluate_formula(text, user, target)`、
`battle_commands(b) -> Array`（角色或职业的战斗菜单；默认是经典四项）、
`row_rate(b, what) -> float`（2003 的队列：来自 `rows` 块的物理伤害倍率）。
