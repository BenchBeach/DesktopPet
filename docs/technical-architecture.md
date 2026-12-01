# MyCat 技术架构

采用 **Swift + AppKit + Core Animation**，用 SwiftPM 构建应用，用构建脚本装配并本地签名 Release `.app`。`scripts/test.sh` 用 Swift 编译器独立运行场景检查。猫咪模式和小房间共用单进程、透明主窗口和菜单栏入口。窗景、人物、道具和宠物由用户事件、系统通知及单次计时驱动。部署目标为 macOS 14.0，以 Apple Silicon 为首测平台。具体交互见 [产品方案](product-plan.md)。

## 模块与事件流

```mermaid
flowchart LR
    Local["猫窗、菜单栏、系统通知"] --> Controller["AppController"]
    Activity["ActivitySampler"] -->|聚合活动| Controller
    Controller -->|事件与时间| Scene["SceneState"]
    Scene -->|变化与下一次截止时刻| Controller
    Controller -->|帧编号和位置| Render["SceneView"]
    Controller -->|安排或取消| Timer["FrameScheduler"]
    Timer -->|单次到期| Controller
```

| 模块 | 职责 |
| --- | --- |
| `AppController` | 管理菜单栏、面板、显示模式和可见性。把本地操作、系统事件和采样结果交给场景状态。 |
| `SceneState` | 用纯 Swift 管理猫咪姿势、人物和道具动作、屏幕频道及彩蛋时间线。接收单调时间，可用模拟时钟测试。 |
| `CatRoutine`、`CatSleep` | 从当前落点和时段选择下一段独立行为。计算坐卧、行走、蹬跳、拨球和鼻涕泡的姿势、落脚点及下一次更新时间。 |
| `FloorPlay` | 计算布老鼠的滑动、追扑、叼持、抱蹬与落地。玩偶跟随猫嘴或前爪的落点。 |
| `RoomPropActivity`、`PropLayers` | 独立累计每件道具的点按次数，计算抽屉滑动、枕头回弹、叶片摆动和连点彩蛋。 |
| `TypingMotion` | 把键盘活动合成前倾、敲键、放松和坐直，保留停顿期间的姿势以便顺势接回。 |
| `MouseMotion` | 管理伸手、握鼠标、点击和收手。小屏箭头从当前点平滑移到下一个点，换回打字时先收手。 |
| `ScreenWork`、`ScreenArtwork` | 每个频道单独跟踪落键进度，用 Core Graphics 生成小屏画面和窗景反馈。 |
| `WindowLight`、`WindowLayers` | 读取本地钟点并混合街景的光色。云在玻璃和树影遮罩内由 Core Animation 驱动。 |
| `SceneView` | 命中场景内的交互区域，把变更后的帧编号、位置及显隐提交到图层。 |
| `FrameScheduler` | 在主队列管理唯一的单次计时器，服务动画、剧情节点、信号灯超时和可选的键鼠采样。 |
| `Artwork` | 加载本地像素素材，用 Core Graphics 组装猫咪动画和道具图集。 |
| `ActivitySampler` | 从 macOS 聚合计数计算本轮打字、移动、点击或静止，并将暂停条件和下一次采样交给同一个调度器。 |
| `RoomAppearance`、`PreferencesController` | 管理窗景和猫咪毛色偏好，通过原生面板与尺寸、安静、跟随和穿透选项一起调整。 |

窗口、菜单、交互状态和图层更新在主线程处理。场景状态使用帧号和布尔值描述变化，控制器把同一轮变化批量提交给图层。

## 窗体与命中

- 配置 `LSUIElement = true`，用 `NSStatusItem` 和 `NSMenu` 提供入口。Finder 再次打开应用时，处理 reopen 事件，显示当前模式并恢复窗口互动。 [LSUIElement](https://developer.apple.com/documentation/bundleresources/information-property-list/lsuielement) · [NSStatusItem](https://developer.apple.com/documentation/appkit/nsstatusitem) · [应用 reopen 事件](https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationshouldhandlereopen(_:hasvisiblewindows:))
- `NSPanel` 使用 `.borderless`、`.nonactivatingPanel` 和 `.floating` 层级，透明背景且关闭阴影。设置 `hidesOnDeactivate = false`，让 `canBecomeKey` 和 `canBecomeMain` 返回 `false`。用 `orderFrontRegardless()` 和 `orderOut` 控制显隐，用 `ignoresMouseEvents` 切换整窗鼠标穿透。 [NSWindow](https://developer.apple.com/documentation/appkit/nswindow) · [非激活面板](https://developer.apple.com/documentation/appkit/nswindow/stylemask-swift.struct/nonactivatingpanel)
- `SceneView` 通过 `acceptsFirstMouse(for:)` 接收第一下点击。将面板坐标转回画布像素坐标，按配置判定窗玻璃、猫、人、屏幕、键盘、鼠标和拖动区。鼠标按下和释放落在同一热点、移动幅度未超过 4 pt 时触发点击。猫咪模式的猫区和小房间的桌沿支持超过 4 pt 后拖动，释放时保存位置。 [AppKit 鼠标事件](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/EventOverview/HandlingMouseEvents/HandlingMouseEvents.html)
- 展开和折叠复用同一面板，尽量保持右下角的参考点。以 `NSScreen.visibleFrame` 约束窗口，空间不足时用 1× 整数倍率。拖放结束时以与窗口相交面积最大的显示器为目标，保存显示器 UUID 和右下参考点在可用区域内的归一化坐标。屏幕拔掉时临时回到主屏右下角，恢复后按保存值定位。拖放结束或重置位置才写入本机偏好。 [屏幕可用区域](https://developer.apple.com/documentation/appkit/nsscreen/visibleframe) · [显示器 UUID](https://developer.apple.com/documentation/colorsync/cgdisplaycreateuuidfromdisplayid(_:))

## 素材与渲染

- 两种模式共用 576 × 384 px 猫咪基础动作图集和 672 × 576 px 日常动作图集。展开时载入 384 × 240 px 布景，并建立 576 × 960 px 人物图集、384 × 96 px 道具图集，以及四张 140 × 122 px 窗景和天空遮罩。小屏用 68 × 45 px 纹理，内容变化时再生成。折叠时释放房间图层和对应图像的引用。 [美术素材与提示词](artwork.md)
- 地台、拱窗和家具直接使用美术文件的 alpha 轮廓。窗外飞机、飞碟和云使用独立的拱形玻璃遮罩。热点和锚点保存在 `RoomLayout`，猫咪和毛线球的互动范围随位置移动。尺寸偏好在本机保存，按当前屏幕可用空间选用整数倍率。
- 多个精灵图层共享 `CGImage`，并用 `.nearest` 保持像素边缘。猫和人物的过渡画格在展开小屋时一次生成。猫的跳跃围绕落脚点做轻微压缩和转身，人物前倾时固定椅脚和下半身。飞机和飞碟用 Core Animation 曲线路径，光束和屏幕亮度用短缓动。 [CALayer](https://developer.apple.com/documentation/quartzcore/calayer) · [关键帧动画](https://developer.apple.com/documentation/quartzcore/cakeyframeanimation)
- 窗景每分钟读取一次本地日历，按时段对相邻色板做平滑混合。系统钟点、时区和唤醒通知会触发重新对时。两片云以不同速度移动，安静模式或窗口隐藏时暂停。云的移动无需应用逐帧提交，低速时向系统请求约 12 fps。转换按本地钟点设定，无需地理位置。
- 窗景和毛色通过 `UserDefaults` 保存。展开小屋时只准备当前窗景的四张色板与天空遮罩。换窗景时更新同一组图层的纹理，保留云的移动进度和正在播放的飞机、飞碟动画。换毛色时从原有素材重建当前猫咪图集，毛色转换在组装动作帧之前完成，逐帧渲染仍从图集取帧。

## 行为、彩蛋与计时

- 两种模式用 `CatRoutine` 安排动作，并避开刚做完的两种行为。猫咪模式在独立的透明画布上复用走路、打盹、醒来伸展和布老鼠追逐。小屋按时段和当前落点选择行为，距离较远时先走过去或跳上桌。点击布老鼠可在两种模式下发出邀请，安静模式在手动互动结束后恢复静置。
- 休息间隙的短步沿用走路画格，落点在同一高度。调度器在休息结束前留出行走时间，原定的下一项日常动作仍按该轮休息的截止时间开始。
- 切换猫咪外观时，主场景在猫咪落稳后暂停它的日常动作。两只猫复用走路和防御图集，临时透明窗只覆盖碰头和进退的区域。临时窗允许鼠标穿透，帧时序沿用原有调度器，动画结束后释放临时窗并恢复猫咪日常动作。
- 打盹时鼻涕泡用独立像素图层膨胀，破裂水点逐渐淡出，随后两张局部头部画格交替。折叠模式重新睡稳后停在静帧。小屋也会在有泡和无泡的打盹间变化。
- 软垫连接桌面和地板落点。地板上的猫按鞋边和玩偶位置走动，叼住玩偶时完成一小段咬玩和放下，再接其他互动。猫和玩偶的地板阴影各自随离地高度变化。
- 彩蛋只接受 `windowGlass` 热点的有效点击。首次点击建立 3 秒窗口，并按 1、2、3 次展示信号格。第 4 次有效点击启动 3.6 秒的剧情，用同一条时间线驱动飞碟、灯、人物、猫和屏幕叠层。冷却截止为剧情开始后 33.6 秒。超时清除信号格，冷却点击只触发短促灯光。剧情期间人物与猫由剧情驱动，屏幕频道仍可切换。
- 隐藏、折叠、屏幕休眠及用户会话切离时清理房间的短动作和点窗计数。系统报告完全遮挡时停止动画和采样。中断中的彩蛋收回到普通姿势，冷却按原截止时间计算。安静待机也撤销自发动作和采样截止任务，直接点击仍可安排短反馈。
- `FrameScheduler` 用 `DispatchSourceTimer` 的 `repeating: .never` 安排最近的截止时间。到期时按实际单调时间定位各动作的当前帧，迟到时直接跳到应显示的帧。一次提交处理同一时刻的多个图层变化。无后续工作时取消计时器，忽略已经取消的调度回调。用 `NSWindow.occlusionState` 和 `NSWorkspace.shared.notificationCenter` 接收可见性与会话状态切换。 [DispatchSourceTimer](https://developer.apple.com/documentation/dispatch/dispatchsourcetimer) · [窗口遮挡通知](https://developer.apple.com/documentation/appkit/nswindow/didchangeocclusionstatenotification) · [NSWorkspace](https://developer.apple.com/documentation/appkit/nsworkspace)

## 可选键鼠跟随

1. **采样条件**。用户从菜单栏开启跟随后，仅在小房间展开、可见、屏幕唤醒、当前会话活跃且安静模式关闭时采样。点击画面道具直接产生本地动作，跟随关闭时也完整可用。
2. **数据来源**。`CGEventSource.counterForEventType(.combinedSessionState, eventType:)` 返回按事件类型聚合的计数。每轮取键盘按下、光标移动、滚动、拖动和鼠标点击的增量，在内存中归约为「打字／移动／点击／静止」。暂停时丢弃上一轮的计数，恢复时重新建立基线。 [Core Graphics 事件计数](https://developer.apple.com/documentation/coregraphics/cgeventsource/counterforeventtype(_:eventtype:))
3. **频率与反馈**。活跃时每 220 ms 采样，连续 12 秒无活动后放缓至 420 ms 并让屏幕渐暗。持续输入会延长敲键片段，最后一次采样脉冲后约半秒开始收手。收手时重新输入会从当前前倾幅度接回。人物实际显示落键画格时，当前频道推进一次。鼠标活动推进像素光标，低电量模式通知则点亮电池图标。 [Apple 低电量模式通知](https://developer.apple.com/documentation/xcode/responding-to-power-notifications)
4. **安全输入**。每轮取计数前检查 `IsSecureEventInputEnabled()`。系统开启安全键盘输入时清空基线并用像素锁图标表示暂停，恢复后重新起算。 [安全事件输入](https://developer.apple.com/library/archive/technotes/tn2150/_index.html)

屏幕频道的进度保存在当前会话里。最近完成的贴纸和保留的猫爪印写入本机偏好。星图连线、编程预览、屋顶回信和猫的触键都复用单次调度。屋顶按发送时使用的方格序列回闪，星座和回信灯都绘制在拱窗遮罩内。

## 资源抽查

启动 Release 版后在可见小屋快速查看 CPU 和物理内存。遇到卡顿或异常增长时，再按对应场景复现。以下两条是此前的实测记录。 [活动监视器进程指标](https://support.apple.com/zh-cn/guide/activity-monitor/actmntr1001/mac)

0.2.0 Release 在 Apple M1 Pro、macOS 26.7.3 上完成一次可见待机抽测。标准大小的小屋保持展开，键鼠跟随关闭，彩蛋结束后连续采样 30.0 秒。MyCat 进程累计使用 0.17 秒 CPU，平均约为单个逻辑核心的 0.57%，采样结束时的 physical footprint 为 27.3 MiB。

0.3.0 Release 在同一台 Mac 上完成一次可见待机抽测。标准大小，小屋的云和键鼠跟随已开启，采样 30.0 秒期间未主动操作。MyCat 进程使用 0.17 秒 CPU，平均约为单个逻辑核心的 0.57%，结束时的 physical footprint 为 20.2 MiB。

## 功能验证

- **状态机**。用模拟时间覆盖 3 秒内第 4 次点窗、计数超时、30 秒冷却、剧情中折叠及计时器迟到。检查剧情结束后猫恢复普通姿势，屏幕保留用户选择的频道。
- **原生窗口**。不同缩放倍率和背景下检查像素边缘与热点。点击和拖动时检查前台应用保有键盘焦点。整窗穿透后点击下方应用，再从菜单栏或 Finder 恢复互动。覆盖拔插显示器、隐藏、屏幕休眠和用户会话切换。
- **键鼠跟随**。在另一应用内分别打字、移动和点击，核对三种预期动作。覆盖关闭跟随、系统权限变化、安全键盘输入和锁屏恢复，验证暂停期间的事件量在恢复后从新基线起算。验证直接点像素鼠标只产生一次反馈。
