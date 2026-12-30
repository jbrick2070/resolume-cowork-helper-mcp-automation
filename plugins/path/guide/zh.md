# 3Dster：快速指南

**放入任意 3D 模型，它就会随着你的音乐动起来。** 免费，适用于 Windows 上的 Resolume Avenue 和 Arena 7.4 或更新版本。旋钮名称在所有国家都是英文，本页说明它们的作用。

## 安装

1. 关闭 Resolume。
2. 把 `3Dster.dll` 和 `3DsterFX.dll` 复制到 `Documents\Resolume Avenue\Extra Effects`。如果用的是 Arena，文件夹名为 `Resolume Arena`。如果没有 `Extra Effects`，请新建一个。
3. 启动 Resolume。**3Dster** 在 Sources 下，**3Dster FX** 在 Effects 下。

## 第一分钟

1. 把 **3Dster** 拖到一个空的 Clip 上。模型会自己转动。把 **Sound From**（在 **Sound** 栏中）设为 **External**，它就会跟着声音输入动起来。如果音乐在 Resolume 的 Clip 里播放，就保留 **Composition**。
2. 按 **Next Scene**。76 个场景会同时设定外观、灯光和动作。
3. 按 **Next Model** 从 38 个模型中选择，或把 Model 设为 **My File**，再把你自己的 3D 文件拖到 **File** 上。
4. 按 **Next Shader** 在背后放上 163 个动态画面之一。在 Model 菜单中选 **No Model**，就只显示着色器。
5. 选择模型 **Robot** 和场景 **Dance Floor**。它会找到节拍并跳起舞来。

## 旋钮

大多数旋钮在折叠栏里，例如 **Sound** 和 **Look**。点击即可展开。

| 旋钮 | 作用 |
|---|---|
| **Drive** | 推动模型：用手、推杆或声音的某个频段 |
| **Music**、**Listen To**、**Sound From** | 自动跟随声音的程度，听哪一段（低音、中音、高音或全部），以及声音从哪里来 |
| **Auto** | 音乐重新进入时，自动换到下一个着色器、模型或场景 |
| **Random**, **Random Back** | 按一下就换一套模型、着色器、外观、颜色和形状，也可以退回。**Keep** 栏里的开关可以保留其中一部分 |
| **Look**、**Skin** | 材质，从铬和玻璃到蓝图，以及叠在上面的科学图案 |
| **Size**、**Spin** | 大小和旋转方向。Spin 在中间时静止 |
| **Explode**、**Shards**、**Split**、**Twist**、**Ripple**、**Lathe**、**Hole** | 把形体拆开、弯曲 |
| **Copies**、**Array**、**Echo** | 最多 40 个副本、排列方式，以及依次穿过它们的节拍 |
| **Object Turn**、**Object Spin**、**Copy Step** | 让每个副本绕自己的轴转动、持续旋转，并让每个副本比前一个多转一点 |
| **Scene Turn**、**Scene Spin**、**Face Camera**、**Solo** | 绕整个场景转动、让每个副本始终面向你，并只在前面显示其中一个 |
| **Camera** | 镜头随音乐自己移动。**Orbit** 在正面左右来回摆动，**Push In** 慢慢靠近并踩着节拍到位，**Fly Past** 从近处掠过，**Cuts** 踩着节拍跳到新的角度，**Director** 把这些全部混合起来 |
| **Text**、**Font**、**Depth** | 立体文字：写什么、用什么字体、有多厚 |
| **Dance**、**Play**、**Smooth** | 跳哪种舞、多快、动作多柔和 |
| **Light**、**Bright**、**Gel**、**Lamps**、**Glow**、**Hue** | 灯光和颜色 |
| **Floor**、**Mirror**、**Level** | 镜面舞台、金属反射着色器的多少，以及着色器的亮度 |

## 你自己的模型

- `.glb` 最稳妥：颜色、贴图、骨骼和最多八段舞蹈都包含在内；形态键（变形目标）不包含。
- `.gltf`、`.fbx` 和 `.obj` 也能带上颜色，只要贴图放在旁边。`.stl` 只有形状。
- 导出前请把文字和曲线转换成网格，并隐藏摄影棚的地面。
- 名称中含有 `screen` 的材质会显示 Clip 或着色器。
- 如果文件无法读取，原因会显示在 **File** 旁边。

## 文字和图形

- 在 Model 菜单中选择 **Your Words**，然后在 **Text** 中输入。`|` 表示换行。**Font** 填写你电脑上某个字体的名称。
- **Shader Letters** 是同样的文字，里面填充着色器；在 **3Dster FX** 中填充的是 Clip。
- 星形、心形、圆环、闪电、方块、箭头和六边形在菜单的最后。
- Model 为 **My File** 时，把 `.svg` 图形放到 **File** 上，它会变成立体形状。请先把其中的文字转换成路径，并展开克隆（`<use>`）。

## 跨年夜

**Countdown** 包中的六个着色器会倒数到跨年夜零点，然后祝大家新年快乐。它们使用你电脑的时钟，请先确认时间准确。

## 小提示

- **不跟着音乐动？** 打开 Resolume 的 Preferences、Audio，在 **Audio Input Device** 选择设备，在 **External Audio FFT Input** 选择它的声道。然后把 **Sound From** 设为 **External**，或调高 **Music**。
- **第一次使用：** 从未在这台电脑上运行过的着色器可能会卡顿一下。演出前请把要用的场景都按一遍，之后就会流畅运行。
- **3Dster FX** 需要两个文件放在同一个文件夹里。
- **换一台电脑：** 把模型文件放进两个插件文件旁边名为 `models` 的文件夹。
- **更新：** 3Dster 每天向 GitHub 询问一次是否有新版本。它只发送自己的版本号。和访问任何网页一样，GitHub 也会看到你的网络地址。不会自动下载任何东西。要关闭，请打开 **Drive** 下面以版本号命名的栏，按下 **Check: On**。
- **卸载：** 删除这两个文件和文件夹 `%LOCALAPPDATA%\3Dster`。
- **闪烁：** 3Dster 按每秒最多三次大面积闪烁（超过画面四分之一）来设计。我们用自己的测量工具检查，并非经过认证的工具。面向观众演出前，请先看一遍自己的演出。

## 一句话介绍

随你的音乐起舞的 3D 模型和着色器。放入自己的文件，或从内置的 38 个模型开始。163 个着色器、76 个场景、11 种外观、六个踩着节拍跳舞的角色。免费且开源。
