import SwiftUI

enum DenPhase { case entryGate, lobby, play, album, settings }

/// 灯下赌庄 根视图：进入时验证一次，之后全程不再要求密码。
struct DenRootView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var engine: DenEngine
    @State private var phase: DenPhase = .entryGate

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            switch phase {
            case .entryGate:
                AppEntryGateView { withAnimation { phase = .lobby } }
            case .lobby:
                DenLobbyView(
                    onPlay: { phase = .play },
                    onAlbum: { phase = .album },
                    onSettings: { phase = .settings }
                )
            case .play:
                DenTableView(onExit: { withAnimation { phase = .lobby } })
            case .album:
                DenAlbumView(onExit: { withAnimation { phase = .lobby } })
            case .settings:
                DenSettingsView(onExit: { withAnimation { phase = .lobby } })
            }
        }
    }
}

// MARK: - 接待厅

struct DenLobbyView: View {
    @EnvironmentObject var engine: DenEngine
    let onPlay: () -> Void
    let onAlbum: () -> Void
    let onSettings: () -> Void
    @State private var chosenFloor: Int = 1
    @State private var showCloth = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        ruleStrip
                        floorPicker
                        startCard
                        quickEntries
                    }
                    .padding(20)
                }
            }
            .navigationTitle("灯下赌庄")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { showCloth = true } label: {
                        Image(systemName: "tshirt").foregroundColor(Theme.accent)
                    }
                    Button(action: onSettings) {
                        Image(systemName: "gearshape.fill").foregroundColor(Theme.accent)
                    }
                }
            }
            .sheet(isPresented: $showCloth) { DenClothView(onDismiss: { showCloth = false }) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("今夜 · 以身作筹").font(.largeTitle.bold()).foregroundColor(Theme.text)
            Text("三层灯笼厅 · 四类赌局 · 输了按衣物层褪 · 全部本机加密")
                .font(.subheadline).foregroundColor(Theme.text2)
        }
        .padding(.top, 8)
    }

    private var ruleStrip: some View {
        HStack(spacing: 14) {
            Label("24 起注", systemImage: "dice.fill")
            Label("7 层衣物", systemImage: "tshirt.fill")
            Label("30 惩罚", systemImage: "bolt.fill")
        }
        .font(.caption).foregroundColor(Theme.accent2)
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var floorPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("选择楼层").font(.headline).foregroundColor(Theme.text)
            ForEach(DenRules.floors) { f in
                Button {
                    chosenFloor = f.level
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(f.name).font(.subheadline.bold())
                            Text("入场 \(f.ante) · 最小注 \(f.minBet) · \(f.handLimit) 手 / \(f.timeLimit/60) 分钟")
                                .font(.caption2).foregroundColor(Theme.text2)
                        }
                        Spacer()
                        if chosenFloor == f.level {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.accent)
                        }
                    }
                    .padding(14)
                    .background(chosenFloor == f.level ? Theme.accent.opacity(0.15) : Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .stroke(chosenFloor == f.level ? Theme.accent : Color.clear, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("选择\(f.name)")
            }
        }
    }

    private var startCard: some View {
        Button(action: onPlay) {
            HStack {
                Image(systemName: "play.circle.fill").font(.title2).foregroundColor(Theme.accent)
                VStack(alignment: .leading, spacing: 4) {
                    Text("入局 · 第 \(chosenFloor) 层").font(.subheadline.bold()).foregroundColor(Theme.text)
                    Text("穿什么、每层值多少，可在右上角衣着里自定义")
                        .font(.caption).foregroundColor(Theme.text2)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(Theme.text2)
            }
            .padding(16).background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .accessibilityLabel("开始入局")
    }

    private var quickEntries: some View {
        VStack(spacing: 10) {
            Button(action: onAlbum) {
                HStack {
                    Image(systemName: "photo.stack.fill").foregroundColor(Theme.accent2)
                    Text("综合相册 · 按族 / 主题 / 时间戳归档").font(.subheadline)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundColor(Theme.text2)
                }
                .padding(14).background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            if let s = engine.current() {
                Button(action: onPlay) {
                    HStack {
                        Image(systemName: "circle.fill").foregroundColor(Theme.danger)
                        Text("继续未完的局 · 第 \(s.floor) 层 · 余 \(s.coins) 注")
                            .font(.subheadline)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundColor(Theme.text2)
                    }
                    .padding(14).background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }
}
