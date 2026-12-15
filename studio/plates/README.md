# 南门集市 · 遮挡补全参考

两次均使用内置 ImageGen 工具。图片是原画研究资料。生成的遮挡区域属于推测，只可用来理解空间和整理道具位置。最终可玩街道和 Blender 镜头没有将这两张图投到建筑上。实机录像见 [雪天镜头](../../tests/Suiyuan-Snow.mp4)，离线渲染见 [三维总场景](../previews/Market-01.png)。

## 第一次 · 街道底板

[输入原图](../../game/art/street.png) → [补全车辆与人群后面的街道](MarketClean.png)

```text
Use case: precise object removal, live-action VFX clean plate for a 3D environment. This is the user's original still, a 16:9 wide shot. Edit this exact photograph in place. Lock the original lens, frame, position of every fixed element, detailed textures, perspective, warmth and exposure. Change ONLY these things: remove absolutely every human being including the woman vendor, seated diners, driver and tiny background pedestrians. Remove the entire orange tricycle and the bus and all movable vehicles. Remove their reflections, all steam from the soup, sparks and visible falling snow particles. Patch the removed regions seamlessly and believably with the scene behind them. Wet dark partly frozen rutted asphalt in the foreground with accurate perspective, thin broken slush, wheel marks, dirty granular snowbanks, shallow sodium gold reflections broken by pebbles. Reveal the full long worn wood and zinc counter running from bottom right towards centre, with a few unoccupied plain rough stools, large stained metal open soup pot, chopsticks in dented tin canister, earthenware and clutter, no people, no hanging utensils in midair. Preserve right ragged snow-loaded deep red canvas with dangling icicles, existing warm tungsten lantern, right weathered hand lettered sign “热汤面”, left repair shop and vertical sign “机修”, existing positions of bridge and all pylons, rampart, greenhouse tops, exact central industrial cooling tower and faint chimney smoke, upper window detail and moody blue steel sky. Maximum true photographed detail, gritty Chinese northern industrial winter, real tactile film-location texture and material history in a softly lit, inhabited but momentarily empty street. Fine microtexture retained into shadows. No artificial sharpening, no painterly surfaces, no game look. Preserve 16:9 horizontal frame to pixel registration as closely as possible. No bars, borders, captions or watermark. Render at maximum available landscape resolution.
```

## 第二次 · 面摊进深

[输入](MarketClean.png) → [补全柜台后面的备餐空间](StallInterior.png)

```text
Use case: precise-object-edit. Input one is an existing VFX clean plate. This output is a secondary occlusion layer,NOT a new composition. LOCK LENS, PIXEL POSITIONS, EVERYTHING OUTSIDE THE LOWER RIGHT CORNER. Keep absolutely identical 16:9 crop and all of the image down to the detail of each light and cable EXCEPT for the lower right area of the noodle shop below its hanging sign. Remove the entire lower right wooden counter, stools, vessels, and all surfaces placed on that counter. Replace just that area with the shadowed inside of this noodle stall a few metres behind the missing counter. Recess into the stall by a metre or two. A dim wall of old worn brown timber planks behind a shelf with a few small dull bronze pots and ceramic jars, worn board floor meeting the slushy street, sodium light as before. Leave the space open to place a 3D person at a counter later. Empty work area. Keep exactly intact the red canopy with icicles, the existing “热汤面” sign and hanging light above it, the left “机修” sign and shop, the exact entire silhouette of all the bridge arches, the tower and the far city, the road with mud and ice, and all other details. No people, no vehicles, no steam from any kitchen, no watermarks. Extremely realistic natural location photography. No added text or glow. Same aspect and size as input.
```

## 街区与室内

外城的[车站、货场和西驿](Outworks-Study.png)与[内城](Citadel-Study.png)分开设计。[食堂、鱼市、泵站和宿舍](Lanes-Study.png)各有自己的轮廓、入口和管线。对应模型见 studio/library 下的 Outworks.blend、UpperCity.blend 和 Lanes.blend。

- 西驿从[体块与机位](WestInn-Blockout.png)发展到[建筑参考](WestInn-Study.png)。
- 食堂从[室内机位](Dining-Blockout.png)发展到[灯光与陈设参考](Dining-Study.png)，[三维实渲](../previews/Dining-24.png)由独立的 Dining.blend 生成。
- 南门以[用户提供的街景](../../game/art/street.png)定位桥梁、塔、路面、摊位和车辆。参考图没有提供背面和被遮挡区域，那些位置由实景比例、通行宽度和功能推定。
