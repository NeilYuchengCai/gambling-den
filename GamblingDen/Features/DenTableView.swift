import SwiftUI
import AVFoundation
import UIKit

/// 赌局桌：四类赌局 + 下注 + 输赢结算 + 褪衣惩罚 + 拍摄 + 位阶。
struct DenTableView: View {
    @EnvironmentObject var engine: DenEngine
    let onExit: () -> Void

    @State private var session: DenSession?
    @State private var kind: GameKind = .baccarat
    @State private var bet: Int = 1
    @State private var lastResult: String = ""
    @State private var penalty: DenTask?
    @State private var showCamera = false
    @State private var showCloth = false
    @State private var showExitConfirm = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                if let s = session {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            headerCard(s)
                            statusCard(s)
                            gamePicker
                            betCard(s)
                            if !lastResult.isEmpty { resultCard }
                            if let p = penalty { penaltyCard(p) }
                            clothCard(s)
                            logCard(s)
                        }
                        .padding(20)
                    }
                } else {
                    ProgressView().foregroundColor(Theme.text)
                }
            }
            .navigationTitle("赌局桌")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("离开") { showExitConfirm = true }.foregroundColor(Theme.text2)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showCamera = true } label: {
                        Image(systemName: "camera.fill").foregroundColor(Theme.accent)
                    }
                }
            }
            .sheet(isPresented: $showCamera) {
                DenCameraView(albumID: session?.albumID ?? "") { assetID in
                    if let id = assetID, let s = session {
                        engine.registerAsset(id, in: s.albumID)
                        lastResult = "影像已加密归档"
                    }
                    showCamera = false
                }
            }
            .sheet(isPresented: $showCloth) { DenClothView(onDismiss: { showCloth = false }) }
            .alert("确认离开", isPresented: $showExitConfirm) {
                Button("继续赌局", role: .cancel) {}
                Button("弃局离开", role: .destructive) {
                    if let s = session { engine.flee(id: s.id) }
                    onExit()
                }
            } message: {
                Text("弃局将保留当前进度，之后可从大厅继续。")
            }
        }
        .onAppear { prepare() }
    }

    private func prepare() {
        if session == nil {
            if let existing = engine.current() {
                session = existing
                bet = DenRules.floors.first { $0.level == existing.floor }?.minBet ?? 1
            } else {
                do {
                    session = try engine.start(floor: 1)
                    bet = 1
                } catch { lastResult = "开局失败，请重试" }
            }
        }
    }

    // MARK: - 卡牌

    private func headerCard(_ s: DenSession) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(DenRules.floors.first { $0.level == s.floor }?.name ?? "赌局")
                .font(.title3.bold()).foregroundColor(Theme.text)
            Text("本局 \(s.caption) · 第 \(s.hand + 1) 手 · 全程本机加密")
                .font(.caption).foregroundColor(Theme.text2)
        }
        .padding(16).cardBackground()
    }

    private func statusCard(_ s: DenSession) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("位阶：\(rankLabel(s))", systemImage: "crown.fill")
                    .font(.subheadline.bold()).foregroundColor(Theme.accent2)
                Spacer()
                Text("筹码 \(s.coins)").font(.title3.bold()).foregroundColor(Theme.accent)
            }
            statBar("服从度", s.obedience, Theme.success)
            statBar("羞耻值", s.shame, Theme.danger)
            HStack {
                Text("深度 D\(s.depth)").font(.caption).foregroundColor(Theme.text2)
                Spacer()
                if engine.isNude(s) {
                    Label("已全裸 · 深度状态", systemImage: "sparkles")
                        .font(.caption).foregroundColor(Theme.accent2)
                } else {
                    Text("剩余衣物 \(s.cloth.filter { $0.isWorn && !s.removedLayerIDs.contains($0.id) }.count) 层")
                        .font(.caption).foregroundColor(Theme.text2)
                }
            }
        }
        .padding(16).cardBackground()
    }

    private func statBar(_ name: String, _ v: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name).font(.caption).foregroundColor(Theme.text2)
                Spacer()
                Text("\(v)").font(.caption.monospacedDigit()).foregroundColor(Theme.text2)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.surface2).frame(height: 6)
                    Capsule().fill(color).frame(width: g.size.width * CGFloat(v) / 100, height: 6)
                }
            }.frame(height: 6)
        }
    }

    private func rankLabel(_ s: DenSession) -> String {
        if s.rankIndex >= 0 {
            return DenRules.upRanks[min(s.rankIndex, DenRules.upRanks.count - 1)]
        } else {
            let i = min(abs(s.rankIndex), DenRules.downRanks.count)
            return DenRules.downRanks[Max(0, DenRules.downRanks.count - i)]
        }
    }
    private func Max(_ a: Int, _ b: Int) -> Int { max(a, b) }

    private var gamePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("选择赌局").font(.headline).foregroundColor(Theme.text)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(GameKind.allCases) { k in
                    Button {
                        kind = k
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: k.icon).foregroundColor(kind == k ? Theme.bg : Theme.accent)
                            Text(k.displayName).font(.subheadline)
                                .foregroundColor(kind == k ? Theme.bg : Theme.text)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(kind == k ? Theme.accent : Theme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
    }

    private func betCard(_ s: DenSession) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("下注（当前 \(bet) 注）").font(.subheadline).foregroundColor(Theme.text)
            HStack(spacing: 10) {
                Button { bet = max(1, bet - 1) } label: {
                    Image(systemName: "minus.circle").font(.title2).foregroundColor(Theme.text2)
                }
                Stepper("", value: $bet, in: 1...max(1, s.coins))
                    .labelsHidden().frame(width: 120)
                Button { bet = min(s.coins, bet + 1) } label: {
                    Image(systemName: "plus.circle").font(.title2).foregroundColor(Theme.accent)
                }
                Spacer()
                Button { bet = max(1, s.coins / 2) } label: {
                    Text("半仓").font(.caption).foregroundColor(Theme.accent2)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Theme.surface2).clipShape(Capsule())
                }
            }
            Button { play() } label: {
                Label("开一把 · \(kind.displayName)", systemImage: "dice.fill").primaryButton()
            }
            .disabled(s.coins <= 0)
        }
        .padding(16).cardBackground()
    }

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("上一手", systemImage: "chart.bar.fill")
                .font(.caption).foregroundColor(Theme.accent2)
            Text(lastResult).font(.body).foregroundColor(Theme.text)
        }
        .padding(16).cardBackground()
    }

    private func penaltyCard(_ p: DenTask) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("输了 · 惩罚任务（D\(p.depth) / 值 \(p.val)）", systemImage: "exclamationmark.triangle.fill")
                .font(.caption).foregroundColor(Theme.danger)
            Text(p.text).font(.body).foregroundColor(Theme.text)
            HStack(spacing: 12) {
                Button {
                    GuidanceManager.shared.speak(p.text)
                } label: {
                    Label("语音播报", systemImage: "speaker.wave.2.fill").foregroundColor(Theme.accent2)
                        .frame(minHeight: 44)
                }
                Button {
                    session = engine.completePenalty(p, in: session!.id)
                    penalty = nil
                    lastResult = "惩罚完成，服从度已增加"
                } label: {
                    Label("完成", systemImage: "checkmark.seal.fill").primaryButton()
                }
            }
        }
        .padding(16).cardBackground()
    }

    private func clothCard(_ s: DenSession) -> some View {
        let worn = s.cloth.filter { $0.isWorn && !s.removedLayerIDs.contains($0.id) }
        let removed = s.cloth.filter { s.removedLayerIDs.contains($0.id) }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("衣着 / 赌注").font(.subheadline.bold()).foregroundColor(Theme.text)
                Spacer()
                Button { showCloth = true } label: {
                    Text("自定义").font(.caption).foregroundColor(Theme.accent)
                }
            }
            Text("身上还有：" + (worn.isEmpty ? "已全裸" : worn.map { "\($0.name)(\($0.stake))" }.joined(separator: "、")))
                .font(.caption).foregroundColor(Theme.text2)
            if !removed.isEmpty {
                Text("已褪下：" + removed.map { $0.name }.joined(separator: "、"))
                    .font(.caption2).foregroundColor(Theme.text2)
            }
            Button {
                if let updated = engine.exchangeCoins(in: s.id) {
                    session = updated
                    lastResult = "换筹：褪下一层，+8 注"
                } else {
                    lastResult = "已无可褪衣物"
                }
            } label: {
                Label("换筹（褪一层 +8 注）", systemImage: "square.stack.3d.down.right")
                    .foregroundColor(Theme.danger).frame(minHeight: 44)
            }
        }
        .padding(16).cardBackground()
    }

    private func logCard(_ s: DenSession) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("账簿").font(.caption).foregroundColor(Theme.text2)
            ForEach(Array(s.log.suffix(6).enumerated()), id: \.offset) { _, line in
                Text("• \(line)").font(.caption2).foregroundColor(Theme.text2)
            }
        }
        .padding(14).cardBackground()
    }

    // MARK: - 执行
    private func play() {
        guard let s = session else { return }
        guard let r = engine.playHand(kind: kind, bet: bet, in: s.id) else { return }
        session = engine.session(id: s.id)
        bet = min(bet, session?.coins ?? 1)
        if r.win {
            lastResult = "赢 · \(r.detail) · +\(max(0, r.payout - bet)) 注"
            penalty = nil
        } else {
            if let c = r.cloth {
                lastResult = "输 · \(r.detail) · 褪「\(c.name)」"
            } else {
                lastResult = "输 · \(r.detail) · 已无衣物可褪"
            }
            penalty = r.task
        }
    }
}

// MARK: - 拍摄

struct DenCameraView: View {
    @StateObject private var capture = VideoCaptureSession()
    let albumID: String
    let onDone: (String?) -> Void
    @State private var notice = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                DenCameraPreview(session: capture).ignoresSafeArea()
                VStack {
                    Spacer()
                    if !notice.isEmpty {
                        Text(notice).font(.caption).foregroundColor(.white)
                            .padding(8).background(Color.black.opacity(0.6)).clipShape(Capsule())
                    }
                    HStack(spacing: 40) {
                        Button("切换") { capture.switchCamera() }.foregroundColor(.white)
                        Button {
                            capture.captureStill { data in
                                guard let data = data else {
                                    DispatchQueue.main.async { notice = "拍摄失败" }; return
                                }
                                do {
                                    let asset = try VideoPipeline.shared.savePhoto(data: data, albumID: albumID, checkItemID: nil)
                                    DispatchQueue.main.async { onDone(asset.id) }
                                } catch {
                                    DispatchQueue.main.async { notice = "保存失败" }
                                }
                            }
                        } label: {
                            Image(systemName: "circle.fill").font(.system(size: 64)).foregroundColor(.white)
                                .overlay(Circle().stroke(Color.gray, lineWidth: 3).frame(width: 76, height: 76))
                        }
                        Button("关闭") { onDone(nil) }.foregroundColor(.white)
                    }.padding(.bottom, 30)
                }
            }
            .onAppear { capture.configure(); capture.startPreview() }
            .onDisappear { capture.stopPreview() }
        }
    }
}

struct DenCameraPreview: UIViewRepresentable {
    let session: VideoCaptureSession
    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        let layer = session.previewLayer ?? AVCaptureVideoPreviewLayer(session: session.session)
        layer.frame = v.bounds; layer.videoGravity = .resizeAspectFill
        v.layer.addSublayer(layer); session.previewLayer = layer
        return v
    }
    func updateUIView(_ uiView: UIView, context: Context) {
        session.previewLayer?.frame = uiView.bounds
    }
}
