# 国王的第 N 位公主 · PrincessIdle

> 国库买不起战马，国王决定用弹弓把勇者直接送到巨龙面前。

一款中文 2D 弹射与放置养成游戏。玩家从手动发射一名勇者开始，用龙嘴里掉出的金币购买科技，逐步建起一支能持续压制巨龙的自动救援队。

**[下载 Windows x64 试玩版 · V0.2](https://github.com/lrygxy/PrincessIdle/releases/tag/v0.2)**　｜　[数值与模拟报告](BALANCE.md)　｜　[全部截图](screenshots/)　｜　[战斗逻辑](systems/battle.gd)

![展翼巨龙战斗实机画面，勇者在空中飞行、挂附，金币落入王城](https://cdn.jsdelivr.net/gh/lrygxy/PrincessIdle@v0.2/screenshots/v0.2-wings.png)

## 第一次营救

在发布页下载 `PrincessIdle-v0.2-Windows-x64.zip`，解压到可写目录，双击 `PrincessIdle.exe`。试玩包内置运行环境，无需安装 Godot。游戏会自动保存，正常关闭后下次可继续。

| 操作 | 游戏中的效果 |
| --- | --- |
| 左键点击龙身 | 向点击位置发射勇者。瞄准随机出现的金环可击破弱点 |
| 研究「连射扳机」 | 花费 45 金币后，可按住左键连续发射，松手即停 |
| 打开科技树 | 选择研究，滚轮缩放，拖动空白处平移。自动装置继续工作 |
| 把压制条打满 | 击退普通巨龙建成蹦床，击退铁鳞巨龙建成机关枪 |
| 打开王室传承 | 查看形态成就与 30 秒 DPS 纪录，确认换代可购买永久天赋 |
| Esc | 关闭科技树或传承面板 |

初次试玩可以观察两种装置怎样改变战斗。蹦床把一批勇者送上高空，落地重击能撬松铁鳞，短时提高全军的压制效率。展翼时，一部分勇者会挂在龙身上，机关枪的连续发射能维持负重，减慢巨龙恢复稳定的速度。

| 铁鳞与重砸 | 22 项科技 | 王室传承 |
| --- | --- | --- |
| ![铁鳞巨龙](https://cdn.jsdelivr.net/gh/lrygxy/PrincessIdle@v0.2/screenshots/v0.2-iron.png) | ![科技分组与价格](https://cdn.jsdelivr.net/gh/lrygxy/PrincessIdle@v0.2/screenshots/v0.2-research.png) | ![传承奖励和下一个里程碑](https://cdn.jsdelivr.net/gh/lrygxy/PrincessIdle@v0.2/screenshots/v0.2-legacy.png) |

## 设计与实现

- **让卡关时的攻击仍有收益。** 有效伤害产生金币，压制另按形态效率累积。即使巨龙的恢复完全抵消压制，玩家仍能购买研究来突破瓶颈。[巨龙规则](systems/dragon.gd) · [金币结算](systems/economy.gd)
- **让后期瞄准仍有价值。** 「全民动员」把近五秒自动装置发射的人数折算为弹弓增援，排除手动发射。固定购买路径模拟中，每秒两次单击的末段手动伤害占比约 14%，研究后长按约 17%。[模拟条件和结果](BALANCE.md) · [武器计算](systems/weapons.gd)
- **用批次控制计算量。** 以 60 Hz 固定逻辑步推进抛物线，同批勇者共享轨迹和命中记录。画面只绘制有限的代表人物，伤害、负重与牺牲仍按人数结算。[战斗循环](systems/battle.gd) · [弹道与区域](systems/flight.gd)
- **保存跨周目进度。** 本地存档保留传承点、永久天赋、公主历史和剧情标志。旧档迁移会退回已移除工位的投入。[存档与迁移](systems/archive.gd)

## 从源码运行

工程使用 **Godot 4.7.2 标准版、GDScript、Compatibility 渲染器**。用 Godot 项目管理器导入根目录的 `project.godot`，完成资源导入后按 F5。主场景是 [Main.tscn](Main.tscn)，逻辑画布为 1920 × 1080，默认窗口为 1152 × 648。需要系统提供中文字体。

若 Godot 命令已加入 PATH，可在项目根目录用 PowerShell 复现检查。两个脚本分别运行场景回归和经济模拟。

```powershell
$env:APPDATA = Join-Path (Get-Location) '.testdata'
$env:LOCALAPPDATA = $env:APPDATA
godot --headless --editor --import
godot --headless --script tools/verify.gd -- --test
godot --headless --script tools/simulate.gd -- --test
```

安装对应版本的官方导出模板后，可通过随仓库提供的 Windows Desktop 预设导出 x64 版本。打包时一并保留 Godot 及其第三方组件的许可信息。

## 版本范围与素材

V0.2 可体验两幕开场、首笔金币对白、三种巨龙形态、两种自动装置、随机弱点、科技研究和多周目传承。第三种形态之后重复升阶。游戏运行时推进挂机进度，关闭期间没有离线收益。当前使用原型美术，正式配乐、完整音效和最终结局尚未加入。试玩包为未签名的 Windows x64 构建。

[art/](art/) 下的角色、场景与装置均为本项目制作的 SVG，金币、压制条、形态反馈等由 Godot 绘制。项目使用 AI 辅助编程与原型素材制作。字体调用系统已安装字体，包内未分发字体文件或第三方音乐。引擎署名与许可详见 [素材及组件说明](CREDITS.md)。
