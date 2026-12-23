# rpgodot_mkr 中文文档

**rpgodot_mkr**（RPG Kit）把 RPG Maker 式的工作流搬进了 **Godot 4.8**。你用自动图块（autotile）画地图，用表单搭建事件，填好数据库，按下“试玩”。对话框、菜单、商店、存档和战斗都由这套工具包提供；等你不再满足于它们时，可以把每一个都换成普通的 Godot 场景。

![Godot 中的地图编辑器](images/editor_rpg.png)

| 你能做出来的东西 | |
| --- | --- |
| ![带对话框的村庄](images/town_intro.png) | ![菜单](images/play_menu.png) |

## 从这里开始

1. **[安装](Installation.md)**：获取 Godot、获取本工具包，打开示例游戏或从零开始你自己的项目。
2. **[编辑器导览](A-Tour-of-the-Editor.md)**：RPG 与 Database 两个标签页，以及值得记住的快捷键。
3. **教程**。每一课都建立在前一课之上，全部做完就是一个小游戏：

| 课程 | 你将学到 |
| --- | --- |
| [1. 你的第一张地图](Lesson-1-Your-First-Map.md) | 新建地图、图块与自动图块、图层、阴影、通行性、区域 |
| [2. 事件与对话](Lesson-2-Events-and-Dialogue.md) | 事件编辑器、事件页、触发条件、图像、显示文本、选项 |
| [3. 门、宝箱、旅店和商店](Lesson-3-Doors-Chests-Inns-and-Shops.md) | 快捷事件、场所移动、独立开关 |
| [4. 开关、变量与剧情](Lesson-4-Switches-Variables-and-Story.md) | 事件页条件、条件分支、一个小的收集任务 |
| [5. 过场动画与公共事件](Lesson-5-Cutscenes-and-Common-Events.md) | 自动执行与并行事件、移动路线、画面特效、公共事件 |
| [6. 数据库](Lesson-6-The-Database.md) | 角色、职业、技能、物品、装备、状态、系统设置 |
| [7. 战斗](Lesson-7-Battles.md) | 敌人、敌群、遇敌、战斗事件、正面/侧面视角、回合制/ATB/CTB |
| [8. 试玩、调试与分享](Lesson-8-Playtest-Debug-and-Share.md) | 调试画面、导出检查、为玩家打包游戏 |
| [图片地图](Image-Backed-Maps.md) | 在绘图软件里整张画出来的地图（“视差地图”）：导航、可以走到后面的前景、事件 |

## 参考

- [从 RPG Maker 转过来](Coming-from-RPG-Maker.md)：RPG Maker 的菜单、标签页和指令在本工具包里分别在哪。
- [导入 RPG Maker 素材](Importing-RPG-Maker-Resources.md)：把你合法拥有的 RPG Maker 2000/2003、XP、VX/Ace、MV/MZ 素材中的美术与音效导进来。
- [MIDI 音乐](MIDI-Music.md)：`.mid` 乐曲如何变成音频，以及如何选择音源库。
- [插件](Plugins.md)：工具包自带的十二个插件（任务、光照、合成、图鉴等等）。
- [事件指令参考](Event-Command-Reference.md)：全部内置指令。
- [消息代码](Message-Codes.md)：`\V[...]`、`\N[...]`、颜色、图标、等待。
- [规则系统](Rule-Systems.md)：Classic、VX Ace 风格和 OSR 的数值与公式。
- [项目文件与 git](Project-Files-and-Git.md)：`rpg/` 里都有什么，以及为什么它的 diff 很干净。
- [面向程序员](For-Programmers.md)：`RPG` 自动加载、自定义指令、扩展、战斗钩子、替换界面。
- [测试工具包](Testing-the-Kit.md)：测试套件与辅助脚本，供贡献者阅读。
- [故障排查与常见问题](Troubleshooting-and-FAQ.md)
- [局限](Limitations.md)：尚未完成或尚未验证的部分。

## 许可

代码为 MIT 许可。`assets/starter/` 中生成的入门美术、图标与音效为 CC0。本仓库**不包含任何 RPG Maker 文件**；导入器只是把你自有的文件复制进你自己的项目，这些文件仍受 RPG Maker 的许可约束。

*教程的编排形式沿用了 RPG Maker 官方新手教程的分步教学风格。本处的文字与图片均为我们自行编写与制作。*
