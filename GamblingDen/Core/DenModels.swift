import Foundation

// MARK: - 赌局：原作四类
enum GameKind: String, Codable, CaseIterable, Identifiable {
    case baccarat   // 庄闲
    case sicbo      // 骰盅
    case poker      // 梭哈
    case highLow    // 高低

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .baccarat: return "庄闲"
        case .sicbo: return "骰盅"
        case .poker: return "梭哈"
        case .highLow: return "高低"
        }
    }
    var icon: String {
        switch self {
        case .baccarat: return "crown"
        case .sicbo: return "dice"
        case .poker: return "rectangle.on.rectangle"
        case .highLow: return "arrow.up.arrow.down"
        }
    }
}

// MARK: - 楼层：原作三层灯笼厅
struct FloorRule: Codable, Identifiable {
    let level: Int
    let name: String
    let ante: Int          // 入场份
    let minBet: Int        // 最小注
    let timeLimit: Int     // 楼层秒数
    let handLimit: Int     // 每层手数
    var id: Int { level }
}

// MARK: - 衣物：可按你的偏好自定义"身上有哪些"，原作 7 层为默认
struct DenCloth: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var stake: Int         // 筹码值（注）
    var layer: Int         // 褪衣顺序：0 最外 → 越大越里
    var isWorn: Bool
    static let defaults: [DenCloth] = [
        DenCloth(id: "coat", name: "外衣", stake: 2, layer: 0, isWorn: true),
        DenCloth(id: "shoes", name: "鞋子", stake: 1, layer: 1, isWorn: true),
        DenCloth(id: "stockings", name: "丝袜", stake: 2, layer: 2, isWorn: true),
        DenCloth(id: "bottom", name: "下装", stake: 3, layer: 3, isWorn: true),
        DenCloth(id: "top", name: "上衣", stake: 3, layer: 4, isWorn: true),
        DenCloth(id: "inner", name: "内衣", stake: 5, layer: 5, isWorn: true),
        DenCloth(id: "base", name: "底衣", stake: 6, layer: 6, isWorn: true)
    ]
}

// MARK: - 惩罚任务：原作 val/depth 分档，文案改成你的偏好（性别中立、卧室、羞辱分级）
struct DenTask: Codable, Identifiable, Hashable {
    let id: String
    let val: Int           // 筹码价值档，输了按 val 决定强度
    let depth: Int         // 1-3 对应轻/中/重，映射 D0-D5
    let category: String
    let text: String
}

// MARK: - 用户偏好：惩罚与赌注规则（不是原作的成人文案，是你的规则）
struct DenRule: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let depth: Int         // D0-D5
    let shameLevel: Int    // L1-L5
}

// MARK: - 会话：一局赌身
enum DenStatus: String, Codable {
    case active, cleared, fled, ruined
}

struct DenSession: Codable, Identifiable {
    var id: String
    var albumID: String
    var startedAt: Date
    var updatedAt: Date
    var status: DenStatus
    var floor: Int
    var coins: Int             // 筹码，起始 24
    var hand: Int              // 当前手数
    var seed: UInt64
    var cloth: [DenCloth]
    var removedLayerIDs: [String]
    var obedience: Int         // 服从度 0-100
    var shame: Int             // 羞耻值 0-100
    var depth: Int             // D0-D5
    var rankIndex: Int         // 位阶：上行到庄家 / 下行到典身
    var log: [String]
    var caption: String
    static func displayName(for d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd-HHmmss"
        return "赌局-\(f.string(from: d))"
    }
}

struct DenAlbum: Codable, Identifiable {
    var id: String
    var sessionID: String
    var caption: String
    var startedAt: Date
    var floor: Int
    var assetIDs: [String]
}
