# 测试工具包

工具包有一套无界面测试，覆盖运行时、编辑器的数据处理以及各导入器。提交改动之前、以及升级 Godot 之后，都请运行它们。

## 运行测试

把 `GODOT` 指向你的 Godot 4.5 **控制台版**可执行文件，或把它的路径单独一行写进 `tools/godot_path.local`（已被 git 忽略）。然后：

```bash
bash tools/t.sh
```

```bash
bash tools/t.sh sample_project
```

第一条运行全部套件；第二条只运行一个套件。`t.sh` 会打印一份精简报告，有测试失败时以非零码退出。你也可以直接调用 Godot：

```bash
godot --headless --path . --script res://tests/run_tests.gd -- --suite=interpreter
```

运行器如何处理问题：

- 触发脚本错误的测试判定为失败，即使它还没执行到断言。
- 卡住的测试在 60 秒后判定为失败。
- 无界面模式退出时，Godot 会打印 "resources still in use" 警告。它们来自引擎的清理过程，不影响结果。

## 测试套件

共有 30 个套件、538 个测试：

| 套件 | 覆盖内容 |
| --- | --- |
| `interpreter` | 调度、取消、调用深度、门的示例以及接触触发 |
| `save` | 存档与读档、迁移、事件执行期间拒绝存档 |
| `import` | 对照样本验证 2000/2003 的 ChipSet 解码与自动图块拼接；来自真实 RTP 的 RPG Maker 文件夹导入结论（水行、调色板透明、JPG、XP/VX/MV 窗口皮肤、被跳过的文件夹、游戏结束、图块集 id） |
| `formula`、`rules` | 安全公式，以及 Classic 与 OSR 规则系统 |
| `battle_core` | 行动顺序、AI、奖励与战斗事件 |
| `battle_styles` | 正面与侧面视角、回合 / ATB / CTB：默认值、侧视站位、战斗者图像链（MV 图集、2003 BattleCharSet、行走图）、动作、ATB 填充顺序、等待与即时时间、敌群页面的回合计数、先制与突袭（遇敌掷骰、战斗处理）、逃跑、交出回合、间距与混合来源的高度、各种组合下的自动战斗 |
| `extension_hooks` | 扩展钩子：入口脚本与游戏信号、设置、存档区块、菜单与设置项、文本代码、条件类型、自定义字段、地图叠加层与角色挂载 |
| `plugins_wave1` | 自带插件：菜单与设置增强、消息代码增强、字母音效、气泡对话、保存与自动存档增强（默认关闭、存档） |
| `plugins_wave2` | 自带插件：任务日志与追踪器、光照与昼夜、物品合成；插件数据库记录类型以及地图/事件页的插件字段 |
| `plugins_battle` | 战斗钩子（确定性、行动/伤害/胜利钩子、战斗者节点、成员过滤），以及敌人计量条、胜利结算、队伍阵型、图鉴插件在各种战斗视角与系统下的表现 |
| `map_editor` | 绘制、撤销（切换地图后同样有效）、用橡皮填充、保留手绘阴影、扩展地图、事件 ID 稳定、地图文件不内嵌 TileSet |
| `editor_data` | 快捷事件、校验器、表单、指令列表、数据库与 JSON 往返；RPG 与数据库标签页不互相覆盖；已删除事件不会复活 |
| `ui_screens` | 每一个默认界面，以及自动战斗 |
| `tools` | 事件搜索、资源、扩展、新建指令、能力检查、规则系统切换、导出阻塞、新建项目、写入恢复 |
| `profiles` | XP、VX/Ace 与 MV/MZ 的图块图、自动图块布局、角色与头像图集，对照黄金样本 |
| `tile_settings` | 图块集通行性与标记覆盖：往返、重建、重置、复制、对话框 |
| `runtime_regressions` | 运行时评审发现的边界情况：会传送玩家的并行事件、失败的传送与读档、重置后的淡入淡出、带淡出的传送后的独立开关、跨存档的暂时消除事件、读档后的图片与 BGS |
| `commands_maker` | 为教程新增的 RPG Maker 指令：播放动画、更改角色图像/名字/等级/经验/技能/装备/职业、透明度、战斗音乐、图块集、远景、战斗背景、获取位置信息、停止 SE、窗口皮肤 |
| `vehicles` | 小船、大船、飞艇：登船、水域规则、降落、乘车状态跨存档与读档 |
| `rules_vx_ace` | VX Ace 风格规则：数值曲线、伤害公式、HIT/EVA/CRI、TP、特性 |
| `states_walking` | 行走中的状态：N 步后解除（载具上不算）、每 20 步的滑落伤害与再生、2000 风格的每 N 步变化、1 HP 保底以及“滑落伤害导致战斗不能”时的游戏结束、伤害地面、跨存档与读档的步数计数、数据库字段与检查 |
| `database_ui` | 数据库表单：载具、条件、运算数模式、图块选择器、职业曲线、自动命名、没有 rpg 文件夹的项目、Maker 视图版本；编辑器 QA 修复：创建后重新载入、Ctrl+S、按标签页检查问题、类型下拉框、改名阻止、朴素的初始值、货币提示、标题图与初始朝向 |
| `event_editor` | 事件编辑器与快捷事件的 QA 修复：VX/MV 项目中的初始音效、稳定的表单布局、未提交的新事件、从 1 开始的 JSON 行号、易读的事件搜索、为地图选取让开的对话框、角色帧预览、新的条件分支类型（含运行时支持） |
| `sample_project` | 通关示例：开场、钥匙、门、米拉加入、一场史莱姆战斗、哥布林王、存档与读档 |
| `export_gaps` | 导出游戏 QA 的结论：各处都能用鼠标与触摸（通过真实视口与 UI 缩放）、手柄摇杆/Start/Back、发布版忽略试玩钩子、战斗与读档后音乐恢复、OGG 循环标签、数字输入、消息跳过、窗口缩放与全屏、本地存档时间、限幅器、干净退出（卸载时取消路线）、压缩的图块集缓存、从菜单运行的公共事件效果 |
| `midi` | MIDI：文件读取器（格式 0/1、节拍映射、running status、SMPTE、CC#111 循环、RMID）、渲染器（时值、音高、包络、延音踏板、弯音、互斥组、发声数上限、不削波、循环点）、导入插件、音源库路径与回退、资源查找中的 MIDI 与混响总线 |
| `qa_playthrough` | 用只按键的 QA 流程通关一款 MV RTP 游戏时发现的引擎缺陷：MV 墙顶、大头像、结束音乐、商店对比、击倒 HP、存档位名称、选项代码、单一货币、信箱式黑边、由事件打开的存档界面、空名字、标签适配、战斗光标 |

## 其他检查

```bash
godot --headless --path . --script res://tools/check_scripts.gd
```

会编译每个脚本，包括测试从不打开的编辑器脚本。

```bash
godot --headless --path . --export-debug "Windows Desktop" build/windows/SampleQuest.exe
```

```bash
build/windows/SampleQuest.console.exe --headless -- --rpg-smoke
```

导出预设会排除编辑器插件、测试、工具和文档，所以导出后的示例恰好证明了运行时在没有编辑器的情况下也能工作。`--rpg-smoke` 会启动新游戏、运行起始地图的事件、打印 `RPG_SMOKE OK ...` 并以 0 退出（失败为 1）。

## 辅助脚本

| 脚本 | 作用 |
| --- | --- |
| `tools/build_sample.gd` | 重建示例的地图与事件 |
| `tools/generate_starter_assets.gd` | 重新生成入门美术与音效 |
| `tools/generate_icons.gd` | 重新生成图标图集与 `icons.json`；`-- --preview` 会写出一张预览图 |
| `tools/screenshot.gd` | 运行游戏并保存截图（`--map`、`--battle`、`--script=wait:1,press:rpg_ok,shot:name`） |
| `tools/editor_preview.gd` | 把地图编辑器和工具窗口渲染成 PNG |
| `tools/plugin_shots.gd` | 在一次运行中开启自带插件并截图 |
| `tools/rm_real_import_check.gd` | 把你自有的 RPG Maker 文件夹导入 `user://` 并渲染一张总览图 |

设置环境变量 `RPG_EDITOR_SHOT=<文件夹>` 后，真正的编辑器会在启动时走过它的主要界面并把截图存到那里。
