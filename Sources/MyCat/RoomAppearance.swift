import CoreGraphics

enum WindowScene: String, CaseIterable {
    case neighborhood, metropolis, countryside

    var title: String {
        switch self {
        case .neighborhood: "暮色小城"
        case .metropolis: "繁华都市"
        case .countryside: "乡村田园"
        }
    }

    var signalPosition: CGPoint {
        switch self {
        case .neighborhood: CGPoint(x: 41.5, y: 45)
        case .metropolis: CGPoint(x: 37.5, y: 26)
        case .countryside: CGPoint(x: 50.5, y: 25)
        }
    }

    var replyPosition: CGPoint {
        switch self {
        case .neighborhood: CGPoint(x: 25, y: 53.5)
        case .metropolis: CGPoint(x: 42, y: 28.5)
        case .countryside: CGPoint(x: 40, y: 33)
        }
    }
}

enum CatCoat: String, CaseIterable {
    case orange, xiaomi, huahua, songshu

    init(savedValue: String?) {
        if savedValue == "brownTabby" {
            self = .huahua
        } else {
            self = savedValue.flatMap(Self.init(rawValue:)) ?? .orange
        }
    }

    var title: String {
        switch self {
        case .orange: "橘猫"
        case .xiaomi: "小咪"
        case .huahua: "花花"
        case .songshu: "松鼠"
        }
    }

    var artDirectory: String {
        self == .orange ? "Art" : "Art/Cats/\(rawValue)"
    }
}

struct RoomAppearance: Equatable {
    var window: WindowScene = .neighborhood
    var coat: CatCoat = .orange
}
