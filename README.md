# Lili · 秋日小庭 / 莉莉与被偷走的风

一个以 `lili.jpg` 为参考的 Godot 4 立体小狗项目。现在有三部分：

- **《芦苇旧桥》冒险关卡**（`F5` 默认进入）：可玩的暖色彩墨动作关卡，用莉莉的鼻子、棍尾、求饶和冲撞去找回风铃碎片。
- **《秋日小庭》肖像**：暖色彩墨加纸纹的绘本场景，可绕到侧面和背面查看。
- **羊毛毡展台**：同一只狗的另一套材质和展示布置。

- **冒险关卡**：[旧桥远景](preview/old-bridge.png) · [守桥兽对峙](preview/old-bridge-fight.png) · [尾巴敲锣](preview/old-bridge-gong.png)
- **暖色水墨**：[完整绘本场景](preview/lili-ink-atelier.png) · [脸部近景](preview/lili-ink-portrait.png)
- **羊毛毡**：[完整展台](preview/lili-atelier.png) · [脸部近景](preview/lili-portrait.png)

## 打开与操作

使用 **Godot 4.5** 导入 [`project.godot`](project.godot)，按 **F5** 进入《芦苇旧桥》。要看彩墨肖像，在编辑器打开 [`scenes/storybook.tscn`](scenes/storybook.tscn) 按 **F6**；要看羊毛毡版，打开 [`scenes/atelier.tscn`](scenes/atelier.tscn)。使用 Compatibility 渲染器，不需要联网、插件或额外下载素材。

### 《芦苇旧桥》

| 操作 | 键位 | 作用 |
| --- | --- | --- |
| 移动 | `WASD` / 方向键 | 沿桥和河岸走动 |
| 闻味 | 按住右键 / `I` | 放慢脚步，地上浮出气味墨线 |
| 棍尾 | `J` | 贴身高伤害、敲铃、把种子打回去 |
| 前爪 | `K` | 抬起前爪快速拍击，也能拍开飞来的种子 |
| 扑 | `L` | 跳起扑向面前的敌人，落地咬一口 |
| 点敌人 | 鼠标左键 | 自动转向并按距离选前爪、棍尾或扑 |
| 求饶 | `Q` | 出现 `？` 时让苔甲兽停手 |
| 冲撞 | `空格` 点按 / 蓄按 | 点按闪避，蓄约 0.35 秒重撞破甲 |
| 撒欢 | `E` | 攒满 3 格起劲后发动爆发 |
| 交互 | `F` | 采松脂、抹气味、拿起／放下锣、拾起、归还、领取 |
| 重来 | `R` | 回到检查点或关卡开头 |
| 镜头震动 | `V` | 开关打击震动 |

两张路线都能拿到第一枚风铃碎片：打退苔甲兽，或在它喘气时求饶、循气味找回它丢失的松果。

打起来不用先对准：**直接点敌人**，莉莉会自己转过去——贴近了抬前爪拍，稍远甩棍尾，再远一点就跳起来扑。飞来的种子也能用前爪或棍尾拍回去。冲撞正面撞上硬壳也会震掉一点力气，撞侧面的裂纹才是双倍伤害。

两个随手可玩的小玩法：

- **松脂香路。** 松树根下共有 3 处松脂，靠近按 `F` 采集（最多带 3 份），再按 `F` 把一份抹在脚下。气味点会一直留在原地；按住闻味时，它周围一段香路都会亮起，即使玩家已经走远，也能靠它读回先前那段路。
- **尾巴敲锣。** 桥头放着一面小锣。靠近按 `F` 拿起，走到想站的地方再按 `F` 放下——锣总会落在身后约一步的位置。只要它落在尾巴的摆动范围内，莉莉就会自己甩尾敲上去，发出「铛——」的金属锣声，撒欢时敲得更急。走开就会停下。

### 肖像场景

| 操作 | 鼠标 | 键盘 |
| --- | --- | --- |
| 旋转视角 | 按住拖动 | 方向键 |
| 拉近 / 拉远 | 滚轮 | `+` / `-` |
| 摸摸头 | 轻点狗狗或点「摸摸头」 | `空格` |
| 还原构图 | 「还原视角」 | `R` |

触屏可以单指拖动、双指缩放，轻点狗狗也会触发反应。从冒险关卡打开肖像后，界面上会出现「返回冒险」。

## 头脸校准与复用

- 彩墨版使用耳尖、额头、瞳孔、鼻翼和垂唇等共 22 个正面对应点校准头部网格。原照只用于在本地烘焙头脸色层；眼睛、鼻子和嘴部有实际体积和遮挡。由于只有一个拍摄角度，侧面、后脑、背部、尾巴和脚爪均为推定，并非测得的形状。
- 将 [`scenes/lili_ink.tscn`](scenes/lili_ink.tscn) 或 [`scenes/lili.tscn`](scenes/lili.tscn) 实例化到游戏场景可单独使用角色，不会附带庭院、展台和界面。角色朝 `+Z`，`+Y` 向上。
- 冒险里的四足形象由 [`scripts/adventure/running_lili.gd`](scripts/adventure/running_lili.gd) 组装：躯干、四肢和尾巴是独立的雕塑网格，头部直接复用肖像里校准过的头。步态、蹲伏和甩尾都在同一套骨骼式节点上做。
- [`scripts/lili.gd`](scripts/lili.gd) 控制肖像的呼吸、眨眼和摸头反应。调用 `pet()` 可以触发反应，也可关闭检查器里的 `Idle Motion`。
- [`materials/ink/lili_ink.gdshader`](materials/ink/lili_ink.gdshader) 提供彩墨色层、积色边缘和纸粒；[`materials/felt.gdshader`](materials/felt.gdshader) 提供羊毛毡材质。毛色定位使用网格坐标，角色转动时不会出现纹理滑动。
- `art/` 已包含烘焙好的网格和色层。修改基础雕塑后才需要重跑 [`tools/bake_lili.gd`](tools/bake_lili.gd)；修改照片对应点后重跑 [`tools/fit_photo.gd`](tools/fit_photo.gd)。

```sh
godot --headless --path . --script res://tools/bake_lili.gd
godot --headless --path . --script res://tools/fit_photo.gd
godot --headless --path . --script res://tools/smoke_test.gd
godot --headless --path . --script res://tools/smoke_test.gd -- felt
godot --headless --fixed-fps 60 --path . --script res://tools/test_adventure.gd
```

只改四足跑姿的雕塑时，用 `--script res://tools/bake_lili.gd -- adventure` 只重烘冒险用的躯干、四肢和尾巴。

关卡截图可以用：

```sh
godot --path . --resolution 1440x900 --script res://tools/capture_adventure.gd -- preview/old-bridge.png scent
godot --path . --resolution 1440x900 --script res://tools/capture_adventure.gd -- preview/old-bridge-fight.png arena
godot --path . --resolution 1440x900 --script res://tools/capture_adventure.gd -- preview/old-bridge-gong.png gong
```

界面使用马善政毛笔楷书（Ma Shan Zheng）、Cormorant Garamond 和 Noto Sans SC，各自的 OFL 许可见 `art/`。

运行场景不加载原始文件 `lili.jpg`，可在导出游戏时排除。
