# 燧原城的双端渲染

从工程根目录打开 PowerShell。脚本使用随工程附带的 Godot 和 Blender，在本地完成三维场景装配。可玩版不读取 Cycles 的成片。

## 修改一个资产

每个 Blender 源库在 studio/library 中都能独立编辑。重新运行某个建模脚本会生成同名工程，先保留手工编辑的副本。只在需要更新对应物件时运行该脚本。truck.py 读取归档的分件网格，保留默认数据源。district.py、people.py 和 assemble.py 读取下面重新采集的实时数据。

- 三轮车车体与轮轴用 truck.py，客车用 coach.py。车牌、线路、车门和悬挂来自实时记录。
- 路边积雪用 snowpack.py，南门雨棚用 arcade.py。更改遮雪几何后用 python tools/studio/shelter.py 更新落雪覆盖高度。
- 内外城用 boroughs.py 配合参数 hd inner 或 hd outer。食堂、鱼市、泵站和宿舍用 lanes.py，食堂家具与供热管用 refectory.py。
- 人物基础网格改变后，同步生成对应的面部形态键和持筷手型。脚本是 tools/heads/build.py、tools/studio/morphs.py 和 tools/heads/meals.py。只改衣料或灯光时无需重新生成基础网格。
- 固定遮光物的分区可用 python tools/studio/shadow_cells.py 重建。运行时比对源文件摘要，缺失或过期时使用源网格投影。

## 采集和复拍

以下命令在 Windows PowerShell 逐行执行。采集使用独立窗口的 Vulkan 渲染设备。离线装配和采集按顺序执行，避免 Windows 在 Blender 读网格期间锁定文件。每条命令应返回 0，出现错误时先检查对应步骤。

```powershell
$Godot = (Resolve-Path tools/Godot_v4.8-stable_win64_console.exe).Path
$Blender = (Get-Content tools/blender/exe.txt -Raw -Encoding utf8).Trim()
function Invoke-SuiyuanStudio([string]$Stage) {
    $Script = (Resolve-Path "tools/studio/$Stage.py").Path
    & $Blender -b --factory-startup --disable-autoexec -t 8 --python-exit-code 5 --python $Script -- @args
    if ($LASTEXITCODE -ne 0) {throw $Stage}
}
& $Godot --path game --audio-driver Dummy --rendering-method forward_plus --rendering-driver vulkan --script (Resolve-Path tools/studio/survey.gd).Path -- live
if ($LASTEXITCODE -ne 0) {throw "Survey failed"}
Invoke-SuiyuanStudio district live hd
Invoke-SuiyuanStudio people live
Invoke-SuiyuanStudio assemble live
Invoke-SuiyuanStudio validate live all
Invoke-SuiyuanStudio check_grip enforce
Invoke-SuiyuanStudio meal_check live enforce all
Invoke-SuiyuanStudio isolate live hd save 1280 19 24 tag=Dining frame=47 tex=2048
Invoke-SuiyuanStudio render 1672 24 1 tag=Film frame=29 tex=1024
& $Godot --path game --audio-driver Dummy --fixed-fps 30 --script res://compare_test.gd
```

打开根目录 Compare.html 对照画面。主街的目标画幅为 1672 × 941，游戏与 Cycles 均使用同一组相机位置、俯仰、偏航和 58 度垂直视场角。第 1 帧对应模拟开始，第 29 帧经过 28 个时间步。两端的飘雪粒子、蒸汽体积、材质、反射算法和色彩映射独立计算。角色的相对摆放与道具握持可以在侧面机位另行检查。

## 游戏走拍

```powershell
& $Godot --path game --audio-driver Dummy --fixed-fps 30 --script res://footage.gd -- tour 1080
ffmpeg.exe -nostdin -y -framerate 30 -i tests/tour/frame_%05d.jpg -frames:v 864 -c:v libx264 -crf 16 -preset veryfast -pix_fmt yuv420p -movflags +faststart tests/Suiyuan-Gameplay.mp4
```

影片使用固定 30 Hz 时间步。实机性能用 test_run.gd 在机器空闲时测量，两个画质档分别传入 --noimages 和 --noimages --low。
