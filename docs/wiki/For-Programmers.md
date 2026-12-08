# 面向程序员

编辑器做出的一切都是纯数据，游戏显示的一切都是普通的 Godot 场景或脚本。这一页说明你可以在哪里接入自己的代码。完整契约见 [docs/ARCHITECTURE.md](https://github.com/barnstorm/rpgodot_mkr/blob/main/docs/ARCHITECTURE.md)。

## `RPG` 自动加载

游戏代码通过 `RPG` 自动加载与运行时对话：

```gdscript
RPG.set_switch("door_unlocked", true)
RPG.set_variable("fish_caught", RPG.get_variable("fish_caught") + 1)
RPG.set_self_switch("town", "chest_1", "A", true)
await RPG.run_common_event("full_heal")
RPG.switch_changed.connect(func(id, on): print(id, on))
```

常用成员：

| 成员 | 作用 |
| --- | --- |
| `get_switch`、`set_switch`、`get_variable`、`set_variable`、`get_self_switch`、`set_self_switch`、`get_self_variable`、`set_self_variable` | 游戏的记忆 |
| `run_common_event(id)`、`run_commands(commands)` | 从代码运行事件指令（可 await） |
| `current_map()` | 正在游玩的地图节点 |
| `extension(id)`、`extension_enabled(id)`、`extension_setting(id, key)`、`option(id, key)` | 扩展及其设置 |
| `map_overlay_layer("map" / "screen" / "hud")` | 用于绘制的一个图层，压在地图、屏幕或 HUD 之上 |
| `attach_to_character("player" / "follower:N" / event_id, node)` | 让某个节点跟随一个角色 |
| `register_text_code`、`register_text_tag`、`register_text_preprocessor` | 新的消息代码 |
| `register_condition_kind(kind, check)` | 新的条件类型 |
| `battle_hook(hook, args, mode)` | 运行一个战斗钩子（见下） |

信号：`switch_changed`、`variable_changed`、`self_switch_changed`、`self_variable_changed`、`title_shown`、`new_game_started`、`game_loaded`、`map_entered`、`map_left`、`player_stepped(cell, region, terrain)`、`menu_opened`、`menu_closed`、`battle_started`、`battle_ended(outcome, result)`、`actor_levelled`、`quitting`、`option_changed`、`message_opened`、`message_char`、`message_closed`、`autosaved`、`game_over_started`、`actor_state_changed(battler, state_id, added)`、`vehicle_entered(kind)`、`vehicle_exited(kind)`、`error_reported`，以及战斗信号 `battle_scene_ready`、`turn_started`、`action_chosen`、`damage_calculated`、`state_changed`、`battler_defeated`、`victory`。

## 自定义事件指令

自定义指令就是扩展里的一个脚本。每个项目都有 `extensions/project/`。

*工具 > 扩展 > 新建指令…* 会生成一个可直接编辑的脚本，并在清单里登记它。之后该指令会出现在指令选择器中，表单由它的字段自动生成。

```gdscript
extends RPGCommand

static func descriptor() -> Dictionary:
	return {"type": "shake_camera", "category": "screen", "label": "Shake camera", "fields": [
		{"key": "strength", "kind": "float", "default": 4.0, "min": 0.0, "max": 32.0},
		{"key": "seconds", "kind": "float", "default": 0.5},
		{"key": "wait", "kind": "bool", "default": true}]}

func summary(args: Dictionary) -> String:
	return "Shake camera: %s for %ss" % [args.strength, args.seconds]

func run(ctx: RPGContext, args: Dictionary) -> RPGResult:
	var done: Signal = ctx.screen.shake(args.strength, args.seconds)
	if args.wait and not (await ctx.wait_signal(done)).ok:
		return RPGResult.cancelled()
	return RPGResult.ok()
```

**字段类型**：`int`、`float`、`bool`、`text`、`multiline`、`choice`（配 `options`）、`ref`（开关、变量、物品、武器、防具、角色、技能、状态、敌人、敌群、地图、事件、公共事件或职业）、`resource`（角色图集、头像集、图片、音乐、音效、场景、战斗背景或图块）、`location`、`facing`、`sound`、`condition`、`operand`、`list`、`object`、`commands`（嵌套指令列表）、`route`。任何字段都可以带 `show_if`、`default`、`min`、`max`、`required`、`label` 和 `help`。`default` 同时决定了指令运行时缺失字段的含义；`new_default` 为在编辑器中插入的指令提供另一个初始值，但不改变已有指令的行为。一条会反复执行 `commands` 字段直到 **跳出循环** 的指令（就像循环那样），要在描述符里 `type` 旁边写上 `"repeats": true`：这样跳进它内部的 **跳转到标签** 会在落点之后继续绕回来。分支不需要额外声明：解释器会从指令的 `commands` 字段自行发现嵌套列表。

**出错时：**

- 未知或被禁用的指令会保留在数据里。它们显示为不可用并阻塞导出，但绝不会被删除。
- 指令出错只会中止那个事件（按 manifest 里的 `error_policy`），并且总是把控制权交还玩家。
- 指令通过 `ctx.wait_signal(...)` 等待，因此被取消的事件（切换地图、读档）能干净地取消它们。

## 扩展

扩展是一个 `extensions/<id>/` 文件夹，里面有 `manifest.json`：

```json
{
	"schema_version": 1,
	"id": "my_ext",
	"name": "我的扩展",
	"version": "1.0.0",
	"api_versions": [1],
	"error_policy": "fail_event",
	"entry_scripts": ["my_ext.gd"],
	"commands": ["commands/do_thing.gd"],
	"settings_schema": [
		{"key": "speed", "kind": "float", "label": "速度", "default": 1.0}
	]
}
```

只有在 *工具 > 扩展* 中开启的扩展才会加载。manifest 可以声明：

| 键 | 你得到什么 |
| --- | --- |
| `commands` | 事件指令 |
| `entry_scripts` | 游戏启动时创建一次的脚本（继承 `RPGExtension` 或任意 Node）。它们会收到 `on_new_game`、`on_game_loaded`、`on_map_entered(map_id)`、`on_map_left`、`on_player_stepped(cell, region, terrain)`、`on_menu_opened` / `on_menu_closed`、`on_battle_started` / `on_battle_ended`、`on_actor_levelled`、`on_actor_state_changed(battler, state_id, added)`、`on_vehicle_entered(kind)` / `on_vehicle_exited(kind)`、`on_game_over_started`、`on_title_shown`、`on_quitting` |
| `settings_schema` | *工具 > 扩展* 中的设置表单，保存在 `rpg/extensions.json`；用 `RPG.extension_setting(id, key)` 读取 |
| `save_sections` | `[{namespace, version}]`：随游戏保存、读取和迁移的数据 |
| `menu_entries` | 主菜单项（一个公共事件、一个场景或一个方法），可带显示/启用条件 |
| `options` | 设置画面上的行；用 `RPG.option(id, key)` 读取 |
| `conditions` | 供事件页条件和条件分支使用的新条件类型 |
| `custom_fields` | 在既有记录类型，以及地图和事件页（“插件字段”）上添加额外数据库字段 |
| `database_types` | 一整个新的数据库标签页，数据存于 `rpg/database/<type>.json` |
| `requires_capabilities` | 该扩展需要规则系统提供什么 |

`addons/rpg/extensions/` 里的十二个[自带插件](Plugins.md)是每一种键的完整示例。

## 消息代码

```gdscript
RPG.register_text_code("XY", func(arg, info): return "[" + arg + "]")
```

代码写作 `\XY[arg]`；标签写作 `<name>`、`<name:arg>` 或 `</name>`。处理函数返回一个 String（会被插入，并继续解析其中的代码），或返回一个 Dictionary，可含 `text`、`bbcode`（格式）、`action`（打字机到达该处时触发的 Callable）、`wait`（秒）或 `flags`（整条消息范围的设置）。

## 运行场景：你自己的小游戏与界面

任何带有 `start(args, context)` 方法、并能发出 `finished(result)` 或 `cancelled(reason)` 的场景，都可以用 **运行场景** 指令从事件启动，结果可存入变量。[`scenes/fishing/`](https://github.com/barnstorm/rpgodot_mkr/tree/main/scenes/fishing) 里的钓鱼小游戏就是一个例子。

若想从代码收拾界面，`rpg.ui.close_all(opts)` 会关闭所有打开的界面——但战斗界面默认会继续运行，因为某条 **战斗处理** 指令正在等它，在等待期间把它关掉会让那个事件永远卡住。想结束战斗，请传入一个结果（`close_all({"battle": "escape"})`；界面有该方法时会调用它的 `force_finish(outcome)`），或用 `{"battle": "close"}` 释放它——此时战斗指令会返回一个错误，由解释器报告（并指出受影响的事件和指令），而不是一直挂着。被其他方式释放的契约界面也会以同样方式返回，因此没有任何界面能让指令卡死。

## 替换默认界面

标题、菜单、商店、存档、名字输入、游戏结束、设置、调试和战斗界面都是 `addons/rpg/runtime/ui/` 里的脚本。把 `rpg/project.json` 的 `"scenes"` 指向你自己的脚本即可替换其中任何一个。战斗还可以按地图（地图属性 > 战斗场景）或按单条“战斗处理”指令替换。

替换用的战斗场景应在构建战场时调用 `rpg.screen.enter_battle(stage, flash_rect)`——`stage` 是承载背景与战斗者的 `Control`，`flash_rect` 是覆盖整个战场、位于战斗者之上但位于窗口之下的 `ColorRect`——并在战斗结束时调用 `rpg.screen.exit_battle()`。注册期间，“色调调整 / 闪烁画面 / 震动画面”指令作用于这个舞台而不是地图，结束后地图自身的画面状态会原样恢复。

## 战斗钩子

默认战斗会调用一些钩子，你可以在入口脚本里用 `on_<hook>` 实现，或连接同名的 `RPG` 信号：

| 钩子 | 可以改变什么 |
| --- | --- |
| `battle_scene_ready(scene)` | （通知） |
| `turn_started(battler)` | （通知） |
| `action_chosen(user, action, targets)` | 返回 `{action, targets}` 替换它们，或返回 `{cancel: true}` |
| `damage_calculated(user, target, action, value)` | 返回新的伤害值 |
| `state_changed(battler, state_id, added)` | （通知） |
| `battler_defeated(battler)` | （通知） |
| `victory(rewards)` | 返回修改后的奖励 |

还有三个战斗会向入口脚本提出的问题：

- `battle_members(members) -> Array`：谁上场（队伍阵型插件用它）。
- `victory_scene(info) -> Node`：一个取代奖励消息的节点（胜利结算插件）。
- `battle_popup(battler, text, style, node) -> Control`：替换伤害弹出（敌人计量条插件）。

`scene.battler_node(battler)` 会给出一个在两种视角下都跟随该战斗者的节点，用于计量条和特效。

## 规则系统

数值与公式位于 `rpg/rules/<name>/rules.json`，外加可选的 `rules.gd`。见[规则系统](Rule-Systems.md)。

## Schema 与工具

- 数据库标签页的 **JSON Schema**（或代码里的 `RPGSchema.write(registry)`）会为事件文件生成 JSON Schema，供 VS Code 补全。
- `--rpg-smoke` 以无界面模式检查一个构建（[第 8 课](Lesson-8-Playtest-Debug-and-Share.md)）。
- 无界面测试见[测试工具包](Testing-the-Kit.md)。
