import Foundation

/// 赌庄引擎：管理赌局会话、庄闲/骰盅/梭哈/高低四类赌局、褪衣惩罚、位阶晋升、加密相册。
final class DenEngine: ObservableObject {
    static let shared = DenEngine()

    private let storage = StorageManager.shared
    private let crypto = CryptoManager.shared

    @Published var sessions: [String: DenSession] = [:]
    @Published var albums: [DenAlbum] = []
    @Published var cloth: [DenCloth] = DenCloth.defaults
    @Published var activeID: String?
    @Published var lastMessage: String = ""

    private let sessionsName = "den.sessions"
    private let albumsName = "den.albums"
    private let clothName = "den.cloth"

    private init() { reload() }

    // MARK: - 持久化
    func reload() {
        sessions = (try? storage.loadCodable([String: DenSession].self, name: sessionsName)) ?? [:]
        albums = (try? storage.loadCodable([DenAlbum].self, name: albumsName)) ?? []
        cloth = (try? storage.loadCodable([DenCloth].self, name: clothName)) ?? DenCloth.defaults
    }
    private func persist() {
        try? storage.saveCodable(sessions, as: sessionsName)
        try? storage.saveCodable(albums, as: albumsName)
        try? storage.saveCodable(cloth, as: clothName)
    }

    // MARK: - 衣着自定义
    func updateCloth(_ list: [DenCloth]) { cloth = list; persist() }
    func setWorn(id: String, worn: Bool) {
        guard let i = cloth.firstIndex(where: { $0.id == id }) else { return }
        cloth[i].isWorn = worn; persist()
    }
    func setStake(id: String, stake: Int) {
        guard let i = cloth.firstIndex(where: { $0.id == id }) else { return }
        cloth[i].stake = max(0, stake); persist()
    }
    var wornCloth: [DenCloth] { cloth.filter { $0.isWorn }.sorted { $0.layer < $1.layer } }

    // MARK: - 开新局
    @discardableResult
    func start(floor: Int) throws -> DenSession {
        let now = Date()
        let albumID = "den-\(Int(now.timeIntervalSince1970))-\(UUID().uuidString.prefix(6))"
        _ = try crypto.albumKey(for: albumID)
        let seed = UInt64(now.timeIntervalSince1970) ^ UInt64(UUID().uuidString.hashValue & Int.max)
        let s = DenSession(
            id: UUID().uuidString, albumID: albumID, startedAt: now, updatedAt: now,
            status: .active, floor: floor, coins: DenRules.startCoins, hand: 0, seed: seed,
            cloth: cloth, removedLayerIDs: [], obedience: 50, shame: 0, depth: min(1, floor),
            rankIndex: 0, log: ["入局 · \(DenRules.floors.first { $0.level == floor }?.name ?? "第一层")"],
            caption: DenSession.displayName(for: now)
        )
        let a = DenAlbum(id: albumID, sessionID: s.id, caption: s.caption,
                         startedAt: now, floor: floor, assetIDs: [])
        sessions[s.id] = s
        albums.insert(a, at: 0)
        activeID = s.id
        persist()
        return s
    }

    func session(id: String) -> DenSession? { sessions[id] }
    func current() -> DenSession? { guard let id = activeID else { return nil }; return sessions[id] }

    // MARK: - 下一手赌局
    /// 返回本手结果：赢/输、赔付、是否褪衣、惩罚任务
    @discardableResult
    func playHand(kind: GameKind, bet: Int, in id: String) -> (win: Bool, payout: Int, cloth: DenCloth?, task: DenTask?, text: String)? {
        guard var s = sessions[id], s.status == .active else { return nil }
        let actualBet = min(bet, s.coins)
        guard actualBet > 0 else { return nil }

        let result = DenRules.resolve(kind, bet: actualBet, seed: s.seed ^ UInt64(s.hand) &* 6364136223846793005)
        s.coins = result.win ? s.coins + (result.payout - actualBet) : s.coins - actualBet
        s.hand += 1
        s.updatedAt = Date()

        var removedCloth: DenCloth?
        var penaltyTask: DenTask?

        if !result.win {
            // 输了：按层序褪一件，并触发惩罚任务
            if let next = s.cloth.filter({ $0.isWorn && !s.removedLayerIDs.contains($0.id) })
                .sorted(by: { $0.layer < $1.layer }).first {
                s.removedLayerIDs.append(next.id)
                s.shame = min(100, s.shame + next.stake * 4)
                s.obedience = min(100, s.obedience + 3)
                removedCloth = next
                penaltyTask = DenRules.penalty(for: next, depth: s.depth, seed: s.seed ^ UInt64(s.hand))
                let humiliation = DenRules.humiliation(depth: s.depth, shame: s.shame, seed: s.seed ^ UInt64(s.hand))
                s.log.append("第 \(s.hand) 手输 · 褪 \(next.name) · \(humiliation)")
            } else {
                // 已全褪：进入典身，服从度大涨
                s.obedience = min(100, s.obedience + 8)
                s.shame = 100
                s.rankIndex = max(s.rankIndex, -3)
                s.log.append("第 \(s.hand) 手输 · 已无衣物可褪，进入典身")
            }
        } else {
            s.obedience = min(100, s.obedience + 2)
            s.log.append("第 \(s.hand) 手赢 · \(result.detail)")
        }

        // 自动晋升判定
        if s.obedience >= 70 && s.rankIndex < DenRules.upRanks.count - 1 {
            s.rankIndex += 1
            s.obedience = 50
            s.log.append("晋升 → \(DenRules.upRanks[s.rankIndex])")
        }
        // 破产判定
        if s.coins <= 0 && !s.removedLayerIDs.isEmpty {
            s.status = .ruined
            s.log.append("筹码耗尽 · 局终")
        }

        sessions[id] = s
        persist()
        return (result.win, result.payout, removedCloth, penaltyTask, result.detail)
    }

    /// 完成惩罚任务：增加服从度与专属值
    @discardableResult
    func completePenalty(_ task: DenTask, in id: String) -> DenSession? {
        guard var s = sessions[id] else { return nil }
        s.obedience = min(100, s.obedience + task.val * 2)
        s.shame = min(100, s.shame + task.depth * 2)
        s.log.append("完成惩罚：\(task.text)")
        s.updatedAt = Date()
        sessions[id] = s
        persist()
        return s
    }

    /// 换筹：付出代价补充筹码
    @discardableResult
    func exchangeCoins(in id: String) -> DenSession? {
        guard var s = sessions[id] else { return nil }
        guard let next = s.cloth.filter({ $0.isWorn && !s.removedLayerIDs.contains($0.id) })
            .sorted(by: { $0.layer < $1.layer }).first else { return nil }
        s.removedLayerIDs.append(next.id)
        s.coins += DenRules.exchangePay
        s.shame = min(100, s.shame + next.stake * 3)
        s.log.append("换筹：褪 \(next.name)，+8 筹码")
        sessions[id] = s
        persist()
        return s
    }

    /// 是否全裸
    func isNude(_ s: DenSession) -> Bool {
        s.cloth.filter { $0.isWorn && !s.removedLayerIDs.contains($0.id) }.isEmpty
    }

    // MARK: - 相册
    func registerAsset(_ assetID: String, in albumID: String) {
        guard let i = albums.firstIndex(where: { $0.id == albumID }) else { return }
        if !albums[i].assetIDs.contains(assetID) {
            albums[i].assetIDs.append(assetID); persist()
        }
    }
    func finish(id: String) {
        guard var s = sessions[id] else { return }
        s.status = .cleared; s.updatedAt = Date()
        sessions[id] = s; activeID = nil; persist()
    }
    func flee(id: String) {
        guard var s = sessions[id] else { return }
        s.status = .fled; s.updatedAt = Date()
        sessions[id] = s; activeID = nil; persist()
    }
    func deleteAlbum(id: String) {
        guard let album = albums.first(where: { $0.id == id }) else { return }
        for assetID in album.assetIDs {
            if let asset = try? storage.loadCodable(MediaAsset.self, name: "asset.\(assetID)", albumID: id) {
                storage.secureDelete(asset: asset)
            }
        }
        try? crypto.destroyAlbumKey(id)
        albums.removeAll { $0.id == id }
        sessions = sessions.filter { $0.value.albumID != id }
        persist()
    }
}
