import Foundation

/// 赌庄规则库：复刻原作「三层灯笼厅 / 以身作筹 / 输了按衣物层褪」骨架，
/// 惩罚与赌注全部换成用户自己的偏好：性别中立、卧室私密、D0-D5 深度、L1-L5 羞辱、跳绳折腿束缚。
enum DenRules {

    // MARK: - 楼层（原作参数）
    static let floors: [FloorRule] = [
        FloorRule(level: 1, name: "第一层 · 暖灯", ante: 40, minBet: 1, timeLimit: 25 * 60, handLimit: 8),
        FloorRule(level: 2, name: "第二层 · 红纱", ante: 80, minBet: 2, timeLimit: 20 * 60, handLimit: 8),
        FloorRule(level: 3, name: "第三层 · 孤灯", ante: 150, minBet: 4, timeLimit: 15 * 60, handLimit: 8)
    ]

    static let startCoins = 24
    static let exchangePay = 8       // 换筹代价
    static let frontPay = [1: 5, 2: 8, 3: 10]  // 前台保安代价

    // MARK: - 上行位阶（从侍者到灯下庄家，14 级）
    static let upRanks = [
        "侍者", "记分", "跑堂", "骰童", "副荷官", "荷官", "主荷官",
        "管账", "楼层领班", "二楼管事", "账房总管", "场子掌柜", "分号东家", "灯下庄家"
    ]
    // 下行位阶（从侍者到典身，8 级）
    static let downRanks = [
        "欠账", "押物", "褪衣", "记名筹码", "台上筹码", "庄家私物", "灯下典身", "彻底归属"
    ]

    // MARK: - 惩罚任务库（30 条，按 val 1-6 / depth 1-3 分档）
    // 文案性别中立、卧室场景、羞耻分级，不用原作成人文案
    static let tasks: [DenTask] = [
        // depth 1 · 轻档（L1-L2）
        DenTask(id: "t01", val: 1, depth: 1, category: "voice", text: "声量清晰复述本局规则一遍，错一字重来。"),
        DenTask(id: "t02", val: 2, depth: 1, category: "pose", text: "站姿定格三十次呼吸，抖动即重新计时。"),
        DenTask(id: "t03", val: 2, depth: 1, category: "count", text: "报数从一数到五十，错数从一起。"),
        DenTask(id: "t04", val: 3, depth: 1, category: "look", text: "正视镜头十秒，目光不得移开。"),
        DenTask(id: "t05", val: 1, depth: 1, category: "voice", text: "说出刚才输掉那一注的金额与原因。"),
        DenTask(id: "t06", val: 2, depth: 1, category: "pose", text: "靠墙站立，双手背后交握，保持两分钟。"),
        DenTask(id: "t07", val: 3, depth: 1, category: "count", text: "倒着报数从三十到一，卡壳重来。"),
        DenTask(id: "t08", val: 2, depth: 1, category: "hold", text: "保持同一姿势直到计时结束，中途移动即加时。"),
        DenTask(id: "t09", val: 3, depth: 1, category: "voice", text: "用平稳语调复述「我自愿入局」三次。"),
        // depth 2 · 中档（L2-L3）
        DenTask(id: "t10", val: 3, depth: 2, category: "touch", text: "隔着现有衣物，沿手臂缓慢划过二十次，动作不得停顿。"),
        DenTask(id: "t11", val: 4, depth: 2, category: "edge", text: "边缘控制：临界面板按「停止 / 继续」指令执行，擅自行动记违规。"),
        DenTask(id: "t12", val: 4, depth: 2, category: "allow", text: "请求许可制：每次动作前须说「可以吗」，未获准不得继续。"),
        DenTask(id: "t13", val: 5, depth: 2, category: "forbid", text: "禁语：接下来三分钟不得发出声音，违反即重计。"),
        DenTask(id: "t14", val: 4, depth: 2, category: "breath", text: "按语音节奏调整呼吸，全程同步。"),
        DenTask(id: "t15", val: 5, depth: 2, category: "pose", text: "单腿站立两分钟，晃动即重来。"),
        DenTask(id: "t16", val: 4, depth: 2, category: "voice", text: "当众复述刚才的错误动作，声量须清晰。"),
        DenTask(id: "t17", val: 5, depth: 2, category: "chest", text: "正视镜头，完成十次深呼吸并保持目光接触。"),
        DenTask(id: "t18", val: 4, depth: 2, category: "open", text: "把尚未褪下的那层再打开一些，站到灯下。"),
        DenTask(id: "t19", val: 5, depth: 2, category: "longer", text: "在计时结束后再坚持三十秒，提前结束记违规。"),
        // depth 3 · 重档（L3-L5）
        DenTask(id: "t20", val: 6, depth: 3, category: "seal", text: "服从宣言：完整说出效忠与服从条款，漏字重来。"),
        DenTask(id: "t21", val: 6, depth: 3, category: "deeper", text: "深度服从：按随机口令链连续执行五个动作，延迟视为违规。"),
        DenTask(id: "t22", val: 6, depth: 3, category: "mouth", text: "禁食禁语三分钟，只按指令回应。"),
        DenTask(id: "t23", val: 6, depth: 3, category: "back", text: "背身等待召唤，未获准不得转身。"),
        DenTask(id: "t24", val: 6, depth: 3, category: "deepest", text: "编号化：本轮以编号自称，禁用第一人称与姓名。"),
        DenTask(id: "t25", val: 6, depth: 3, category: "edge", text: "边缘控制加码：连续三次临界面板指令，全部服从。"),
        DenTask(id: "t26", val: 6, depth: 3, category: "toy", text: "道具任务（如已选购）：按指令使用并回报感受。"),
        DenTask(id: "t27", val: 6, depth: 3, category: "hold", text: "束缚：唯一允许方式为跳绳将单腿大腿与小腿折叠绑起，十分钟内解开。"),
        DenTask(id: "t28", val: 6, depth: 3, category: "nude", text: "全裸定格：褪尽所有衣物后站定，接受审视与拍摄。"),
        DenTask(id: "t29", val: 6, depth: 3, category: "voice", text: "羞耻复述：说出自己本轮的服从评分与羞耻值，不得回避。"),
        DenTask(id: "t30", val: 6, depth: 3, category: "seal", text: "契约复签：确认本局赌约条款，签名留痕。")
    ]

    // MARK: - 赌局输赢（原作四类，纯随机 + 概率）
    /// 返回 true = 玩家赢
    static func resolve(_ kind: GameKind, bet: Int, seed: UInt64) -> (win: Bool, payout: Int, detail: String) {
        var h = seed
        func rnd() -> UInt64 {
            h = h &* 6364136223846793005 &+ 1442695040888963407
            h ^= h >> 33
            return h
        }
        let roll = rnd() % 1000
        switch kind {
        case .baccarat: // 庄闲约 50/50
            let win = roll < 500
            return (win, win ? bet * 2 : 0, win ? "闲家胜" : "庄家胜")
        case .sicbo: // 骰盅：大/小，约 48.6%（去掉豹子）
            let d = Int(roll % 6) + 1
            let big = d >= 4
            let win = (roll % 1000) < 486
            return (win, win ? bet * 2 : 0, "骰点 \(d) · \(big ? "大" : "小")")
        case .poker: // 梭哈：高牌对决
            let mine = Int(rnd() % 13) + 1
            let theirs = Int(rnd() % 13) + 1
            let win = mine > theirs
            return (win, win ? bet * 2 : 0, "我方 \(mine) / 对方 \(theirs)")
        case .highLow: // 高低：猜中约 50%
            let guess = Int(rnd() % 2)
            let actual = Int(rnd() % 2)
            let win = guess == actual
            return (win, win ? bet * 2 : 0, "猜 \(guess == 0 ? "高" : "低") · 实为 \(actual == 0 ? "高" : "低")")
        }
    }

    // MARK: - 输了以后：按衣物层序褪 + 触发惩罚任务
    /// 返回本次要褪的衣物与对应惩罚任务
    static func penalty(for cloth: DenCloth, depth: Int, seed: UInt64) -> DenTask {
        let eligible = tasks.filter { $0.depth <= depth }
        var h = seed ^ UInt64(cloth.layer + 1)
        h = h &* 6364136223846793005 &+ UInt64(cloth.stake)
        let idx = Int(h % UInt64(eligible.count))
        return eligible[idx]
    }

    // MARK: - 羞辱话术（L1-L5，按深度与服从度生成）
    static func humiliation(depth: Int, shame: Int, seed: UInt64) -> String {
        let l = min(5, max(1, depth + (shame >= 70 ? 1 : 0)))
        let pool: [Int: [String]] = [
            1: ["姿势不对，重来。", "我数到三。", "声量再清楚一点。"],
            2: ["说出你刚才的错误。", "复述一遍规则。", "当着镜头再说一次。"],
            3: ["你只是这里的受训者。", "记住你的位置。", "编号报出来，不要用名字。"],
            4: ["从现在起，用编号称呼自己。", "报告要用第三人称写。", "你的身份由这场局决定。"],
            5: ["服从度已经公开，继续。", "你的价值就在这张评分表上。", "没有许可，不得抬头。"]
        ]
        let arr = pool[l] ?? pool[1]!
        return arr[Int(seed % UInt64(arr.count))]
    }
}
