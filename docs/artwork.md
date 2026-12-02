# MyCat 像素美术

房间、人物和猫咪素材使用内置图像生成工具制作。导入时将房间缩至 384 × 240 像素，并在保留透明度的情况下把人物和猫咪裁切为原生应用使用的姿势表。道具、光效和动作切换由 Swift 实现。

| 素材 | 应用内用途 |
| --- | --- |
| [DuskRoom.png](../support/Art/DuskRoom.png) | 透明轮廓的拱窗、软垫、带大屏的书桌与地台 |
| [Tabby.png](../support/Art/Tabby.png) | 坐姿、闭眼、趴睡、抱起、受惊及弓背歪头 |
| [ClockOut.png](../support/Art/ClockOut.png) | 人物起身、站定与两步走路；四张透明画格以鞋底为共同基线 |
| [Person.png](../support/Art/Person.png) | 四种完整坐姿，包含双腿、鞋和椅轮 |
| [AppIcon.icns](../support/AppIcon.icns) | 以橘猫和拱窗组合的 macOS 应用图标 |
| [CatLife.png](../support/Art/CatLife.png) | 睡醒伸展、四步步态、起跳落地和拨毛线球 |
| [CatWash.png](../support/Art/CatWash.png) | 四帧舔爪、抬爪、擦脸颊和放爪 |
| [CatHabits.png](../support/Art/CatHabits.png) | 六帧交替踩奶和抬头看窗 |
| [CatFloor.png](../support/Art/CatFloor.png) | 九帧蹭腿、扑玩偶和叼咬 |
| [CatPlay.png](../support/Art/CatPlay.png) | 八帧后腿挠耳后、抱玩偶和侧躺蹬腿 |
| [WindowCity.png](../support/Art/WindowCity.png) | 繁华都市，远处楼群和穿过街区的车流灯带 |
| [WindowFields.png](../support/Art/WindowFields.png) | 乡村田园，农舍、田埂和远山 |

## 小咪、花花和松鼠

macOS 版为每只猫加载六张独立的透明姿势表。小咪保留自然直立的三角耳、银灰背毛与深色尾尖。花花保留绿眼、白围脖与蓬松的长尾。松鼠保留鼻梁白纹、白腿与橘色背斑。原始照片用于造型参考，应用中只收录像素画。[三只猫的素材目录](../support/Art/Cats)

使用内置图像生成工具。每次绘制使用下方的通用提示、一段对应角色描述和一段动作说明。后续动作还参考同一只猫的首张坐姿表。每张姿势表均按脚底与动作接触点对齐到 96 × 96 px 画格。布老鼠的叼起、抬头和侧抱位置按每只猫的嘴与前爪单独标定。侧抱时将近侧爪尖叠在老鼠上方。

<details>
<summary>展开角色与动作绘制提示</summary>

```
Use case identity-preserve. Make production game animation sprites for MyCat. Reference image 1 identifies the real pet; draw that animal alone. Image 2 specifies pixel-art style, camera, posture, relative sprite placement and the exact row/column order. Replace the orange model in every cell with this particular photographed cat. Use polished warm-edged small-scale hand-pixelled silhouettes, natural cat anatomy, accurately recognizable markings. Side three-quarter view facing RIGHT in every cell. Give legible clustered pixels, consistent cat proportions and stable markings and fur length. Each cell shows one whole cat on GENUINELY transparent alpha, generous clear gutters. No extra animals, humans, furnishings, props, shadows, matte, rectangular backdrops, type, symbols, lines or borders. Keep rows and columns regularly spaced with absolutely no clipping or overlap.

Xiaomi (小咪), the silver-shaded cat in the foreground of the portrait. A plush, sturdy, round-faced silver-white cat, two naturally upright triangular ears angled slightly outward, with visible pink inner ears, large dark olive-gold eyes, a pale white blaze down the nose, white cheeks, throat/chest and paws, pale silvery gray back with delicate darker graphite ticking and subtle forehead stripes, ringed thick gray tail with a charcoal tip. Keep the pointed ear tips clearly visible above the crown in every action.

Huahua (花花), a LONGHAIRED dark brown tabby-and-white cat, bright pale leaf-GREEN eyes, tall upright tufted ears, rosy brown nose, dark forehead M, warm tan facial tufts and cheeks, broad fluffy WHITE throat ruff/bib, white mitten toes and white hind socks, dark mackerel-striped brown flanks, full flowing feathered belly and enormous bushy plume tail. The fluffy silhouette, green eyes and contrasting white bib are crucial.

Songshu (松鼠), an orange-and-WHITE bicolor. Predominantly WHITE face below the eyes, white muzzle with a clear white blaze up the middle of the nose between warm ginger forehead/ears. Olive-amber eyes. Lush white collar, belly and long clean white legs and feet. One solid ginger saddle over the upper back, white mid-flank, another ginger rump patch and a furry ginger tail. Soft medium-length fur, pink nose, upright ears. Keep the large areas of pure white and distinct patches; this is a bicolor, not a full orange tabby.

12 sprites, EXACTLY 3 columns × 4 rows, portrait grid. Row 1 sit with open eyes, same pose closed eyes, curled up asleep. Row 2 gathered paws while being gently carried (no person), sitting upright alert, defensive arched-back standing with bristled tail and tilted head. Row 3 three low kneading poses with alternating front paws. Row 4 three seated looking poses, looking level, slightly upward, then farther upward. Match cell order in the pose reference exactly.

12 sprites EXACTLY 4 columns × 3 rows. Row 1 curled sleep head down; waking head raised but body down; classic deep front stretch with rump raised, front feet reaching right; rising. Row 2 a genuine four-beat WALK cycle moving to the right, near and far paws alternate, same body scale. Row 3 coil into takeoff; AIRBORNE jumping right body extended and paws off floor; forepaws landing; seated reaching forward to tap an invisible ball. Same gestures and facing as reference.

9 sprites EXACTLY 3 columns × 3 rows. Row 1 walk up with tail high, eyes closed rubbing cheek to the right on an INVISIBLE leg, step through. Row 2 crouch low ready to hunt, pounce/reach one paw forward, sink into a low two-paw hold. Row 3 lower muzzle to pick up invisible mouse, lift head gripping it, then carry it in a standing pose. No toy or human visible. Follow reference locations and gestures.

12 sprites EXACTLY 4 columns × 3 rows. Row 1 sits, raises a HIND paw toward ear, scratches behind ear with hind foot, lowers hind paw. Row 2 gather an invisible toy, roll on side holding it with forepaws, a hind-leg bunny kick, retract kicking leg; both near-side forepaws naturally bent. Row 3 the four precise FACE WASH poses: lick back of lifted paw, raise flexed forepaw under cheek, tilt cheek into paw, lower that paw and relax. EXACTLY two forelegs: ONE planted forepaw and ONE raised forepaw in every washing frame. Leave a visible gap between the SINGLE supporting forepaw and the fluffy tail. No drawn mouse.

Image 3 is the approved pixel sprite character design for this same cat. Use it for face, markings, body proportions and exact palette only; follow image 2 for poses, frame count and layout. Draw different poses in every cell and leave 8% clear outer gutters.
```

</details>

## 猫咪动作的造型基准

补画动作时以 `Tabby.png` 左上格的坐姿作角色参考，核对三笔额纹、奶油色口鼻与胸口、眼形和右上侧的暖光。洗脸、踩奶、看窗、地板互动、挠耳和抱玩偶的动作表按这个基准重绘。炸毛单独替换基础表右下格，保留歪头、弓背和竖尾的剪影。

同一段动作共用缩放比例，按足底或侧躺时身体的最低处对齐 96 × 96 画格。在每只猫的动作表中分别核对五官、花纹和落脚位置。叼玩具和捡礼物还要带着实际道具回放，检查道具和嘴的接触点。

## 后腿挠痒和布老鼠打闹

使用内置图像生成工具，以 `CatLife.png` 为角色和像素画风参考。将两行动作对齐足底，用面积采样缩放并保留透明度，打包成 384 × 192 px 的 `CatPlay.png`。上排是四个挠耳后姿势，下排是抓住、侧躺和蹬腿姿势。布老鼠由应用单独绘制，抱着时藏在前爪下方。

```
Use case: identity-preserve.
Asset type: one production-ready transparent pixel-art sprite sheet, eight full-body poses for the same cozy desktop pet. Input image 1 is the current orange tabby animation sheet, supplied only as the character, pixel-art, and palette reference. Make a separate NEW landscape sheet with four equal columns and two equal rows. Preserve the same small ginger tabby, copper-orange fur, dark russet stripes, cream muzzle and chest, green-amber eyes, thick striped tail, body proportions, three-quarter side view facing RIGHT, cozy warm shading and crisp hand-pixelled texture. Make the character immediately recognizable as the reference. All eight sprites use the same scale with feet or the lowest grounded flank on a shared baseline within each cell. Center each body horizontally with generous clear gutters. Leave each entire cat visible, including tails and toes.
Top row from left to right, a continuous slow seated ear-scratching cycle. 1: seated on its haunches, tilts its head slightly toward its near shoulder as it lifts the near hind foot halfway from the floor. 2: same planted front paws and hips, eyes pleasantly squinted with the near hind toe pads tapping just behind the visible ear. 3: same silhouette and anchor, raised hind paw pulls a little down and away from the ear ready for the next tap. 4: near hind paw lowers back by its hip, head lifts partway in a relaxed finish. Make the bend of the hock and the fact that the scratching foot is a HIND paw clear. Keep just one lifted hind paw, both front paws stay grounded.
Bottom row from left to right, a continuous plush-toy wrestling cycle. 1: quick near-ground gathering pose with both forepaws curved toward an imaginary small object in front of its chest. 2: same cat has gently flopped onto its side with its head still to the right and hips to the left, forepaws curled around a small EMPTY pocket below its chest, knees tucked, tail lying left. 3: same side-lying body, head, chest, tail and front paw anchors, one hind leg distinctly extends toward the empty pocket in a soft cat bunny kick, the other hind leg tucked. 4: same side-lying cat retracts the first hind leg while the other extends a little, playful loose eyes and paws. Preserve the small transparent unoccupied pocket between the forepaws and hind feet on all three side-lying cells because a tiny separate plush prop will be composited there in the app.
True transparent RGBA outside the cats and between cells. No toy drawn anywhere, no floor, room, cast shadow, vignette, outlined tile backgrounds, gridlines, labels, text, or additional animals. Crisp clustered game pixels and coherent frames that stay readable when each tile is downsampled to 96 by 96 pixels. Exactly eight distinct cats, one per cell in the ordered four-by-two grid.
```

## 可切换窗景

都市、田园窗景使用内置图像生成工具，由文字生成原始插画，再以面积采样缩至 140 × 122 px。应用将它们合成在同一扇拱窗内，沿用窗台花盆，并为云层、上午、白天和夜晚生成各自的遮罩与色板。

### 繁华都市

```
Use case: stylized-concept.
Asset type: a finished pixel-art exterior background plate for the inside of an existing desktop companion window. Image 1 is the pixel-art technique and warm color relationship reference only. Draw the OUTSIDE landscape edge to edge, on a single nearly square landscape rectangle roughly 7:6. The result will be sampled at exactly 140 by 122 art pixels and viewed inside an arch that trims the top corners. Keep the identifying objects away from crop corners. The actual arch, room, furniture, interior plants and characters are absent. Fill the rectangle completely with opaque landscape. Masterfully crisp discrete square pixel clusters, fine selective dithering, dimensional silhouettes built in layered distance, rich colors with limited strong accents. No photographic blur, borders, graphic UI, text, signatures, or watermarks. Keep an open dusk sky with unobstructed blue-violet upper half and warm subdued apricot near the horizon. Use tiny quiet painterly pixel wisps only. All the source detail should read at final icon-sized scale.
Subject: a lively contemporary metropolis seen from an elevated neighborhood, with a dense layered downtown skyline and subtle rush-hour life. Compose several tall distinct skyscraper silhouettes, closely spaced medium-height rooftops with warm lit windows, and a curved multi-lane road marked with tiny white and red traffic glints toward the bottom. Keep the tallest central silhouette below the upper third and most rooftops in the lower half of the plate. Deep indigo glass, plum masonry, touches of copper and a few electric teal window accents. Use a coherent composition that is visibly more bustling and vertical than the quiet skyline in the reference. Buildings should have simple strong window groupings and a clean contrast against the sky. No recognizable real-world skyline, advertising, signs, or giant sun or moon.
```

### 乡村田园

```
Use case: stylized-concept.
Asset type: a finished pixel-art exterior background plate for the inside of an existing desktop companion window. Image 1 is the pixel-art technique and warm color relationship reference only. Draw the OUTSIDE landscape edge to edge, on a single nearly square landscape rectangle roughly 7:6. The result will be sampled at exactly 140 by 122 art pixels and viewed inside an arch that trims the top corners. Keep the identifying objects away from crop corners. The actual arch, room, furniture, interior plants and characters are absent. Fill the rectangle completely with opaque landscape. Masterfully crisp discrete square pixel clusters, fine selective dithering, dimensional silhouettes built in layered distance, rich colors with limited strong accents. No photographic blur, borders, graphic UI, text, signatures, or watermarks. Keep an open dusk sky with unobstructed blue-violet upper half and warm subdued apricot near the horizon. Use tiny quiet painterly pixel wisps only. All the source detail should read at final icon-sized scale.
Subject: a pastoral village landscape with gently rolling jade and olive hills in layered silhouettes, quilt-like cultivated plots, an old low ivory farmhouse with a rust-red roof and a small shed, a few lively trees, and a pale winding lane that runs toward the viewer. Put the farm and crop rows in the lower half where they stay readable, hills rising behind them and a low dark olive hedgerow on one side. Dusty sage, fresh leaf green, wheat gold, plum distant hills, a few warm windows. A peaceful lived-in working village with field texture and some small details rather than an empty generic lawn. Keep sky above the hills open, including the center for animated cloud sprites. No furnishings, potted plants or figures in the foreground and no giant sun or moon.
```

## 无台灯书桌与放大显示器

使用内置图像生成工具局部编辑 `DuskRoom.png`。将修过的桌面与监视器重新定位到 384 × 240 px 的原始画布。场景里的抽屉和枕头沿用原画切片，右侧上部叶片独立渲染。小鱼干、刺绣猫爪、花瓣和蝴蝶用原生像素绘制。

```
Use case: precise-object-edit.
Asset type: an edited transparent pixel-art background for an existing desktop companion. Image 1 is the exact edit target. The composition is already final. Make just two localized changes on the right-hand desk and preserve the original at every other location. Keep the original wide 8:5 canvas, window, window-seat pillows, flowers, furniture, drawer fronts, desk edges, wood grain, right leafy plant, narrow floor plinth, and all exterior alpha exactly in place, with the same proportions, viewpoint, material palette and crisp pixel clusters.
Remove the entire brass desk lamp to the left of the monitor, including the shade, arm, support and round foot. The air where it was is genuinely transparent and the short strip of desktop beneath it is continuous matching walnut with matching edges and no obvious bright orange footprint.
Replace the existing narrow monitor with a moderately larger single front-facing monitor in the same thin deep-plum and graphite style, with the simplified small stand still resting on the same desktop line. Use the extra area to the left and above the old monitor. Keep the right side of the monitor immediately beside the existing right foliage, and preserve that foliage. As normalized coordinates of the whole canvas, aim for an uninterrupted rectangular dark inactive display from x=64.3 to 84.9 percent and y=34.6 to 54.2 percent, with a thin antique-plum dark frame. The actual 384-by-240-pixel game version has an active display from x=247 to 326 and y=83 to 130; the painted stand meets the top of the desk around y=148. The screen's face is flat, dark and blank for a separately composited interface, no onscreen graphics, writing, shine stripes, or letters. Small negative space remains between the rounded window and the desk. No new objects, characters, wall, shadows outside the room, checkerboard, or blur. Output the full scene with genuine transparent alpha.
```

## 地板上的猫

使用内置图像生成工具，以 `CatHabits.png` 为角色与画风参考。九帧在保持透明度的情况下重新对齐足底，组为 288 × 288 px 姿势表。布老鼠用同一套原生像素绘制逻辑制作，可以在地上滑动，也可以挂在猫的嘴边。

```
Use case: stylized-concept.
Asset type: one production sprite sheet of nine genuinely transparent pixel-art frames for the MyCat desktop companion.
Image 1 is the existing character and style reference, not the layout or edit target. Draw the very same small adult orange tabby. Keep its dark ginger stripes, cream throat, muzzle and toes, big amber-green eyes, long striped tail, warm copper light and deep warm plum outline. Use crisp discrete pixel clusters and the same recognizable anatomy. Keep feet, tail and both ears fully inside each cell. Use the same side-on three-quarter view facing right in every tile, and the same general scale.
Make exactly ONE square sheet with a regular 3-column by 3-row grid of equal cells, twelve percent blank alpha gutters around each cell, feet aligned to the same baseline near the bottom of the cells, no visible grid.
ROW 1 is rubbing a person's invisible calf. Left: walks up gently with its tail held high and the cheek turning slightly outward. Middle: pauses on planted paws, raises and tilts its head toward the right, closes its eyes and leans its cheek outward with a naturally curved shoulder, as a real cat scent-marking a leg. Right: finishes the side rub with one step, the shoulder and cheek slightly stretched forward, tail still upright and softly curled. The target is fully invisible.
ROW 2 is catching a soft toy. Left: playful low stalking crouch, ears alert, chest down, rear slightly raised, focused on an invisible ball on the ground to the right. Middle: short low pounce to the right with both forepaws reaching forward, hindquarters following, not a tall jump. Right: soft landing with forepaws planted, head lowered to study the prey, locked low pose.
ROW 3 is gently picking up and mouthing a plush mouse that will be composited later. Left: low crouched cat with nose and mouth close to the ground, reaching for an imaginary object. Middle: head lifts a little, mouth slightly open around an invisible small thing in front of its lips, soft eyes, all four paws grounded. Right: nearly the same planted pose, eyes soften and head tip or mouth changes slightly as it mouths the invisible toy. Mouth stays visible in every frame.
Show only the cat. The person, toy and floor are fully absent. Real transparent alpha throughout, clean silhouette edges, no fake checkerboard or colored plates, no cast shadows, no scenery, no text, no borders, no markings outside the sprite. Keep the cat readable as polished pixel art at about sixty screen pixels tall.
```

## 洗脸

使用内置图像生成工具，以 `Tabby.png` 左上格为参考重绘四帧。四帧共用缩放比例，一只前爪始终撑地，另一只从胸前抬起。卷尾和支撑爪之间留出透明空隙，在桌宠的实际尺寸下也能看清。

第一轮绘制动作。

```
Using the top-left seated orange tabby in the reference as the character model, draw FOUR registered animation keyframes of a cat washing its cheek. Square transparent sprite sheet, 2 columns x 2 rows. Same full cat in each quadrant, facing right in side-three-quarter view, same rump, curled tail wrapped around rear feet, planted far forepaw and baseline in every frame. Frame 1 top left: cat dips its nose to lick the back of its slightly lifted near forepaw, a tiny pink tongue touches fur at chest height. Frame 2 top right: tongue tucked away, eyes softly closed, bent near foreleg lifts the small mitten-like paw to its lower cheek; cat tilts its head down toward the paw. Frame 3 bottom left: it rubs its cheek sideways against the OUTSIDE of the curled forepaw. The head does much of the movement, muzzle and eyes stay clearly readable, wrist flexed inward, elbow low and close to the ribcage, hand stays below eye level. Frame 4 bottom right: it lowers that paw toward the ground, lifts its head, contented half-blink. Emphasize natural domestic-cat joint anatomy and soft folded foreleg. Match the reference's mature tabby proportions, orange and cream markings, dark reddish-brown pixel outline, golden rim light, crisp clustered pixel art at small game sprite scale. Draw each full silhouette with generous alpha gutters, no labels, no props, no floor or shadows. Actual transparent background.
```

第二轮校正前腿。

```
Precise anatomical correction to this exact 2×2 sprite sheet, all four panels. Each drawing currently has an unwanted EXTRA front leg/foot on the floor. Fully remove this limb in every panel. At the floor line the only two shapes should be (left) the thick ringed curled tail and (right) ONE cream paw connected to ONE slim straight planted foreleg. Open a clearly visible transparent gap between the tip of the tail and this single foot. Absolutely no tiny cream nub/toes, extra central foot or extra leg behind the visible one. The hind paws are tucked entirely beneath the rump and tail, both invisible. Top left especially: REMOVE the entire prominent straight striped foreleg running from the shoulder to the ground immediately right of the tail, and its cream toes. The foreleg ending at the raised licking paw needs to join the near shoulder directly, bending forward over the chest. Preserve the lifted or lowering paw and the other slim supporting foreleg. In the other three panels erase the little foot and dark vertical limb lodged between the tail and larger foot. The two visible paw tips per cat are ONE at the cheek or in midair and ONE on the floor. Copy the same simple lower-body silhouette with a single upright weight-bearing foreleg across all four panels. Preserve the same tabby, fur colors, crisp pixels, cheek grooming poses, face, scale, location, 2×2 arrangement and transparent background. No text, scenery or shadows.
```

## 踩奶和看窗

以下是原九帧动作表的生成提示。现用的 `CatHabits.png` 保留踩奶和看窗两行，尺寸为 288 × 192 px。睡姿和甩头沿用现有猫素材，鼻涕泡和破裂水点由原生像素图层绘制。

```
Use case: stylized-concept.
Asset type: nine transparent pixel-art animation frames for the existing MyCat native desktop pet.
Image 1 is the character and pixel-art reference only. Draw exactly the same small adult orange tabby with dark ginger stripes, a cream throat, muzzle and toes, big amber-green eyes, a full striped tail and warm copper lamplight. Match the reference's discrete pixel clusters and palette, colored dark contours and crisp sprite edges. Keep body proportions, face, markings, paw positions and visual scale consistent from frame to frame. View the cat in its existing side-on three-quarter view, facing right with both front paws readable.
Make ONE square sheet divided into an exact equal 3-column by 3-row grid with large genuinely transparent gutters. One whole cat per cell, including all feet and the full tail. Align the feet to a common baseline near the bottom of each cell without touching edges. Each row is a single shot of the same cat.
Row 1, washing its face while seated on its haunches with tail curled on the ground: left frame raises one front paw under its pink nose and licks that paw; middle frame closes its eyes while the raised paw wipes across the cheek; right frame lowers the paw halfway back toward the ground, eyes relaxed. Keep rump, tail and other forepaw planted.
Row 2, kneading a soft surface in a long low standing crouch facing right: left frame shifts weight onto the visible left paw as that paw presses down and the farther paw curls up; middle frame shifts weight forward on both paws; right frame presses the farther paw as the nearer paw curls up distinctly. Keep hips and tail in place, the alternation is in the front paws and shoulders. No actual surface in the illustration.
Row 3, gazing up while seated: left frame sits with its head level and relaxed; middle frame pricks up its ears and lifts its chin toward the upper right; right frame continues gazing upward with a slight committed tilt of its head and a small tail-tip shift. Keep its hindquarters and paws planted, three clearly related drawings.
Use a genuine alpha-transparent backdrop in every cell, no colored plates, cast shadows, textures behind the characters, checkerboard, furniture, props, borders, numbers, or writing. Keep silhouette edges clean and the cat readable at about sixty screen pixels tall.
```

## 透明摆件布景与全身人物

摆件的新底图和人物姿势表使用内置图像生成工具制作。导入时先按透明度混合颜色，再缩放像素素材，以保留家具轮廓与人物发丝的边缘。应用图标沿用橘猫姿势表中的坐姿。

```
Use case: stylized-concept. Asset type: a finished game environment background plate for a premium desktop companion, genuine transparent PNG, wide landscape 8:5. Image 1 is a MOOD AND WORLD reference only. Redesign that warm violet twilight reading room as a beautifully finished miniature walnut diorama meant to sit directly on the player's desktop. Give it a genuinely die-cut silhouette and intentional negative space. Absolutely no flat external room wall, cropped backdrop, holes punched through a rectangle, image border, floor extending outside the object, drop shadow or glow outside the object, visible checkerboard, text or logos. Every area around the miniature and between separate pieces of furniture opens to fully clear alpha. Masterful crisp 32-bit pixel art, subtle pixel dithering, a considered color script of luminous apricot, plum, warm cherrywood, desaturated copper and cool indigo, refined texture clusters and beautifully finished joinery.
Use a nearly straight front-on side view. Build the objects on a single continuous slim walnut floor plinth with a neat carved bevel and shadows confined to its top. Keep the plinth near the very bottom, extending from approximately x 4% to 96% and y 91% to 98%. Its top shows a little runner rug and open wooden floor where a seated person and chair will be composited. On the left, x 5–51%, build a tall round-topped walnut window unit with a gold bead detail and one uninterrupted clear large pane, a jewel-like violet evening skyline, warm little rooftop windows and an open swath of blue sky. Shape the outer silhouette along that actual curved window crown. Put a deep purple upholstered bench with two small cushions immediately beneath it, seat level around y 79–82%, a clear middle for a cat. On the right, x 57–95%, a walnut desk on real legs reaches to the plinth, tabletop around y 68–72%. A slim upright front-facing horizontal computer monitor with a perfectly straight axis-aligned dark rectangular screen sits at x 69–89%, y 39–60%. Leave a tabletop strip clear for keyboard, mouse and a tiny ball. Add a single brass amber desk lamp, and a tasteful climbing potted vine at the right edge. Furnishings are the actual outer silhouette. Keep open air above the desk, around the lamp and above the monitor, between the curved window and desk, and between the desk legs under the tabletop. Transparent negative space is a designed part of the miniature. Composition is precise so independent cats, a full-body seated programmer and moving props can be composited. Leave the central foreground x 45–67%, y 31–93% open, with the platform underneath. Zero people, zero animals, zero chair, no drawn keyboard, no mouse, no lettering. Output one meticulously finished isolated game scene.
```

```
Use case: identity-preserve. Asset type: a production-ready 2-column by 2-row animation sprite sheet, transparent alpha. Image 1 is a reference for the programmer's identity, knit clothes, hair, headphones and warm blue-hour pixel palette. Draw that SAME adult brunette in a dark teal sweater, copper-and-evergreen headphones and dark plum trousers, completely visible head-to-toe in each of FOUR seated poses. Three-quarter SIDE VIEW facing RIGHT at a desk. Realistic seated posture, thighs from hip to bent knees, calves from knee to trouser hem, and both identifiable warm brown shoes firmly on an invisible floor. Her body and her dark vintage office chair are COMPLETE in every tile, including a visible full chair base reaching to the same floor and the bottom of both shoes. This is specifically a FULL BODY sprite from top of hair to shoe soles, generous alpha gutters and at least 7 percent clear margin under every pair of feet. No hard straight cropped bottom, missing anatomy, floating knees, transparent checker pattern, floor, desk, glow, typography or grid lines. Show only character and their complete chair. Refined discrete pixel art with beautiful organic color clusters and rim light rather than painterly blur. Keep the chair column and shoe soles aligned across the entire 2 by 2 sheet, same scale and framing in all cells. Top left: rest, right forearm comfortably at the approximate height of a desk. Top right: turns toward the LEFT and waves naturally with one hand, feet still grounded. Bottom left: leaning forward slightly and typing, forearms horizontal, hands at the invisible keyboard. Bottom right: near forearm extended a little farther to the right to operate a mouse, natural elbow angle. Consistent chair, floor level, clothing, tilt, and identity. Actual transparent alpha only outside character and chair.
```

## 猫咪日常动作

```
Use case: stylized-concept. Asset type: a production-ready transparent 4-column × 3-row pose sheet for a 2D pixel-art desktop pet. Image 1 is the character reference only. It shows the exact same orange tabby that must animate. In all twelve cells, show ONE full uncropped orange tiger tabby with cream muzzle and chest, caramel stripes, dark burgundy outlines, amber-green eyes, warm amber edging, textured detailed hand-crafted pixel shading with genuinely crisp pixel clusters. Match the character proportions and size across all cells. Consistent rigid side view facing RIGHT for movement, with a little of its face visible. Twelve discrete silhouettes in twelve equally spaced cells, clear alpha gutters on all four sides, no overlapping cells, consistent baseline within each row. Use image-generation output in wide landscape aspect. Entire background and gutters actual TRANSPARENT alpha, no checkerboard painted in, trees, props, shadows, text, divider lines, or halos. Each animation frame has a visibly DIFFERENT gesture. Top row left to right: (1) sleepy cat with head tucked and eyes closed, (2) cat waking with eyes partly open and head lifting but body still low, (3) full downward cat stretch, long front paws reaching to the right with its rump raised and eyes squeezed shut, (4) getting back up after the stretch, head midway up with shoulders rising. Middle row is four DISTINCT quadruped walk-cycle steps: (1) near front and far rear paw reaching forward, (2) paws passing under belly and near rear paw lifted, (3) far front and near rear paw reaching forward, (4) far rear paw lifting under belly, with low body and tail curving softly. Use the same face in all four. Bottom row: (1) takeoff crouch, chest low and rear compressed, (2) airborne leaping right, extended paws and tail, (3) landing, forepaws braced and hindquarters still a little raised, (4) sitting low with one front paw extended to TAP an invisible yarn ball, head slightly tilted and other paws visibly grounded. Return the twelve-pose sheet with cleaned, truly transparent background.
```

## 早期原型的房间底图

```
Use case: stylized-concept. Asset type: the unobstructed pixel background plate for a tiny native desktop pet scene, wide landscape 8:5. Create an original, sophisticated hand-crafted pixel-art reading nook and computer desk at blue hour. Pixel craft is paramount: genuinely discrete square-pixel clusters, deliberate 2–3 tone surface shading, fine selective dithering, sophisticated color ramps, crisp restrained outlines, a sense of depth. Aim for a lovely professionally art-directed 32-bit cozy adventure game environment, with details that still read clearly when viewed at 384 by 240 pixels. Avoid big flat shapes, smudgy painterly effects, exaggerated lighting, 3D, smoothing, interface chrome, letters, numbering, and watermarks. Camera is straight-on, side-view room diorama, edge-to-edge, precise mostly horizontal/vertical architecture with a little angled depth on the furniture.
Layout is for separately composited sprites. Left: an expansive inset walnut-framed window, roughly x 5 to 52 percent and y 7 to 59 percent, one uninterrupted rectangular pane of glass. Outside is a violet and navy twilight sky with a soft apricot horizon and a finely dotted skyline, a few little rooftop silhouettes and illuminated windows. Keep the mid/upper sky open so a tiny spaceship can fly across. Under the window a tidy built-in deep window bench with an EMPTY muted indigo and ochre cushion at x 14 to 33 percent, y 78 to 88 percent, enough open wall above for the cat. Right: a walnut computer desk, work surface around y 71 to 76 percent of image, monitor at x 67 to 91 percent and y 34 to 64 percent. The monitor is frontal with an upright horizontal 4:3 rectangular display and a blank dark inky face. Leave the desk in front of the monitor clear for a separate keyboard and mouse. A small warmly shaded brass desk lamp, narrow book shelf and a trailing plant add a few distinctive accents. Keep the lower middle at x 44 to 65 percent open, with the warm shaded wall and floor visible behind the place where a seated person sprite and chair will go. High-quality wood-grain pixel clusters and a few cast shadows. A beautiful intimate contrast of copper lamplight and lavender-blue window light. Scene contains ZERO people and ZERO animals, no chair, no keyboard, no mouse, no UI or lettering. One finished game background plate.
```

## 早期原型的人物姿势

```
Use case: stylized-concept. Asset type: native desktop pixel art animation sheet on transparent alpha. Four different poses of one original cozy seated programmer, strictly a 2-column by 2-row even grid with generous transparent gutters around every tile, all four sprites fully in frame. Same attractive adult in all four pictures, short curly dark brown hair with bronze rim highlights, large muted evergreen and copper over-ear headphones, deep teal textured sweatshirt, very dark plum trousers. Seen side-on as if seated at a desk facing right, at a slight three-quarter angle from behind, mid-scale full seated body from head to knees including the narrow dark walnut-and-oxblood desk chair they are sitting in. The four frames have consistent seated hip anchor, silhouette scale, chair design and lighting. Top left is relaxed at desk, wrist at rest extended forward a little. Top right turns head and upper torso to look LEFT over shoulder toward the cat, one hand making a gentle small wave; lower body and chair stay aligned. Bottom left leans forward to type, elbows bent, both hands aimed right at an invisible keyboard. Bottom right extends the leading forearm a little farther to the RIGHT to reach an invisible mouse, head looking toward the computer. No physical desk, no monitor, no other objects except their chair. Dim violet shadow colors, copper and amber-gold right rim lighting and highlights, and a little cool blue from window on left. Gorgeous skillful hand-clustered small square pixels and tasteful dithering, sharp enough to read at roughly 100 px sprite height. No text, grid lines, halos, floor, shadows, background hard corners, or extra props, real transparency.
```

## 橘猫姿势表透明化

```
Use case: background-extraction. Image 1 is the edit target. Preserve only the original six-cell composition and the original tabby drawings in the first FIVE cells. Remove the sixth drawing altogether and leave the lower right cell empty. Precisely isolate the five remaining beautiful hand-pixelled orange-tabby poses on genuine alpha transparency by removing every trace of the milky off-white matte, grey cast shadows and previously filled background. All gutters and the empty bottom-right cell must have true alpha zero. Carefully keep the existing crisp pixels, fur details and face shapes, and preserve the positions, sizes and orientation of the five poses. No new poses or design changes, no cast shadows, no edge halo, no text or framing. Transparent game sprite sheet with five intact cleanly cut out cats.
```

## 橘猫弓背防御姿势

```
Use case: identity-preserve. Asset type: one transparent animation sprite for the desktop pet app. Image 1 is the character reference sheet, especially the original orange tabby at the UPPER LEFT. Show exactly that one authentic domestic tabby in the startled Halloween-cat defensive pose, full body, three-quarter side view facing right. This is a natural cat action. Its rump and shoulders form a very HIGH rounded arched back from tense posture and raised fur, all four paws planted and visibly braced, orange tabby fur puffed out, tail high with a little hook and puffed fur. Lower the head below its shoulders and make the round orange head visibly tilted to one side toward the viewer, crooked ear line, expression startled and comically indignant with wide warm amber-green eyes. Show the back as NORMAL fluffy orange striped fur, with a crisp furry silhouette. Preserve the adult cat's original cream muzzle, chest, asymmetrical sienna stripes, eyes, warm amber rim light, small chocolate wine-colored outline, and nuanced professional 32-bit pixel art, genuine discrete sharp square pixels. No dinosaur parts, no spines, no sail, no armor, no spikes, no accessories. No typography, icons, floor or shadows. Isolate the exact sprite with plenty of space on all sides on genuine transparent alpha. One single sprite centered with the entire tail and all paws visible.
```
