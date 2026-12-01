# DesktopPet · MyCat

MyCat 是一个住在 Mac 桌面上的像素小猫。可以把它的小屋展开，也可以折叠成猫咪和一只布老鼠。支持橘猫和狸花猫两种外观。

## 效果预览

![两间像素小屋，窗外分别是都市傍晚和田园白天](docs/screenshots/room-scenes.png)

左边的橘猫被摸得眯起眼，右边的狸花猫正抱着布老鼠玩。

![折叠模式下的小猫在吹鼻涕泡、用后脚挠耳后和抱着布老鼠](docs/screenshots/compact-mode.png)

折叠模式的三帧动作，从左到右是打盹冒泡、后脚挠痒、抱布老鼠。

## 下载与安装

需要 macOS 14 或更新版本。预编译包适用于搭载 Apple 芯片的 Mac。下载 `MyCat-v0.9.0-macos-arm64.zip`，解压后把 `MyCat.app` 拖到「应用程序」并打开。入口在菜单栏的猫耳图标。 [GitHub Releases](https://github.com/BenchBeach/DesktopPet/releases/latest)

预编译包使用 ad hoc 签名，首次打开时 macOS 可能要求手动确认。 [Apple 的应用开启说明](https://support.apple.com/zh-cn/102445)

## 快速上手

- **摆放和切换模式**。首次启动时，小屋出现在主屏右下角。拖桌沿或折叠后的猫咪可以移动位置。右键小屋或点菜单栏图标可展开或折叠、喂鱼、隐藏和退出。
- **换窗景和外观**。在「小屋设置」选择暮色小城、繁华都市或乡村田园，也可以选择橘猫或狸花猫。窗景随本地时间变光，偶尔有云和飞机飞过。「显示大小」有小、标准、大三档，小屋和折叠后的猫咪共用这项设置。也可以在这里开启鼠标穿透。
- **看猫咪换班**。切换「猫咪外观」时，新猫在附近出现，走两步和原来的猫碰头。两只猫弓背歪头，原来的猫倒退两步淡出。
- **陪小猫玩**。点猫可以摸它，点毛线球能邀请它上桌。连续玩几轮布老鼠，会轮流看到追扑叼玩和抱住后蹬腿。猫平时会走动、洗脸、用后脚挠耳后，也会打盹冒鼻涕泡。折叠后它也会继续活动。
- **玩桌面小道具**。点显示器可以切换迷你编程、星图、像素画板和屋顶信号。点小屋键盘可推进当前项目。抽屉、枕头和花盆都有连点彩蛋，三秒内点窗玻璃四次会招来飞碟。
- **跟随键鼠**。开启「跟随电脑键鼠」后，人物会跟着打字或伸手握鼠标，小屏也会响应。安静模式暂停自发动作，仍可点击互动。

## 隐私

键鼠跟随是可选功能，只使用 macOS 提供的活动事件计数。窗景、外观、窗口位置和画板上的贴纸、爪印保存在本机。应用可以离线运行。

## 从源码构建

项目使用 Swift、AppKit 和 Core Animation。构建需要带 Swift 6 的 Xcode Command Line Tools。

```sh
git clone https://github.com/BenchBeach/DesktopPet.git
cd DesktopPet
./scripts/build-app.sh
open dist/MyCat.app
```

运行 `./scripts/test.sh` 检查猫咪活动、键鼠反馈、窗景和彩蛋时序。用 `open dist/MyCat.app --args --cat` 可以直接进入小猫模式。

[产品方案](docs/product-plan.md) · [技术架构](docs/technical-architecture.md) · [美术素材](docs/artwork.md)
