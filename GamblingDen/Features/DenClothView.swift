import SwiftUI

/// 衣着自定义：开局前决定"今晚身上有哪些"，每层筹码值可调。穿着清单即赌注清单。
struct DenClothView: View {
    @EnvironmentObject var engine: DenEngine
    let onDismiss: () -> Void
    @State private var draft: [DenCloth] = []

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("衣着 / 赌注清单").font(.title3.bold()).foregroundColor(Theme.text)
                            Text("勾选今晚身上有哪些；每层值多少注由你定。输了按层序褪，赢可赎回。")
                                .font(.caption).foregroundColor(Theme.text2)
                        }
                        ForEach(draft.indices, id: \.self) { i in
                            clothRow(i)
                        }
                        HStack {
                            Button("恢复默认 7 层") {
                                draft = DenCloth.defaults
                            }.font(.caption).foregroundColor(Theme.accent2)
                            Spacer()
                            Text("共 \(draft.filter { $0.isWorn }.count) 层 · \(draft.filter { $0.isWorn }.reduce(0) { $0 + $1.stake }) 注")
                                .font(.caption).foregroundColor(Theme.text2)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("衣着")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        engine.updateCloth(draft)
                        onDismiss()
                    }.foregroundColor(Theme.accent)
                }
            }
        }
        .onAppear { draft = engine.cloth }
    }

    private func clothRow(_ i: Int) -> some View {
        let item = draft[i]
        return HStack(spacing: 14) {
            Button {
                draft[i].isWorn.toggle()
            } label: {
                Image(systemName: item.isWorn ? "checkmark.square.fill" : "square")
                    .font(.title2).foregroundColor(item.isWorn ? Theme.accent : Theme.text2)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.subheadline)
                    .foregroundColor(item.isWorn ? Theme.text : Theme.text2)
                Text("第 \(item.layer + 1) 层褪").font(.caption2).foregroundColor(Theme.text2)
            }
            Spacer()
            Text("\(item.stake) 注").font(.caption).foregroundColor(Theme.accent2)
            Stepper("", value: Binding(
                get: { draft[i].stake },
                set: { draft[i].stake = $0 }
            ), in: 0...20).labelsHidden().frame(width: 110)
        }
        .padding(14)
        .background(item.isWorn ? Theme.surface : Theme.surface.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
