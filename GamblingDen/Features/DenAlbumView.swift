import SwiftUI

/// 综合相册：按 楼层 → 时间戳 归档（赌庄只有单一主题，楼层即分类）。全部影像 AES-256-GCM 加密。
struct DenAlbumView: View {
    @EnvironmentObject var engine: DenEngine
    let onExit: () -> Void
    @State private var selectedAlbum: DenAlbum?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                if engine.albums.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.stack").font(.system(size: 48)).foregroundColor(Theme.text2)
                        Text("尚无加密影像").font(.subheadline).foregroundColor(Theme.text2)
                        Text("在赌局桌点相机拍摄，影像会加密存入这里")
                            .font(.caption).foregroundColor(Theme.text2)
                    }
                } else {
                    List {
                        ForEach([3, 2, 1], id: \.self) { floor in
                            let items = engine.albums.filter { $0.floor == floor }
                            if !items.isEmpty {
                                Section(DenRules.floors.first { $0.level == floor }?.name ?? "第\(floor)层") {
                                    ForEach(items) { album in
                                        Button {
                                            selectedAlbum = album
                                        } label: {
                                            HStack {
                                                Image(systemName: "lock.shield.fill").foregroundColor(Theme.accent)
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text(album.caption).font(.subheadline).foregroundColor(Theme.text)
                                                    Text("\(album.assetIDs.count) 张影像 · 加密存储")
                                                        .font(.caption).foregroundColor(Theme.text2)
                                                }
                                                Spacer()
                                                Image(systemName: "chevron.right").foregroundColor(Theme.text2)
                                            }
                                        }
                                    }
                                    .onDelete { idx in
                                        for i in idx {
                                            engine.deleteAlbum(id: items[i].id)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("综合相册")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("返回") { onExit() }.foregroundColor(Theme.text2)
                }
            }
            .sheet(item: $selectedAlbum) { album in
                DenAlbumDetailView(album: album)
            }
        }
    }
}

struct DenAlbumDetailView: View {
    @EnvironmentObject var engine: DenEngine
    let album: DenAlbum
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                VStack(spacing: 12) {
                    Image(systemName: "lock.shield.fill").font(.system(size: 40)).foregroundColor(Theme.accent)
                    Text(album.caption).font(.headline).foregroundColor(Theme.text)
                    Text("\(album.assetIDs.count) 张影像 · AES-256-GCM 加密")
                        .font(.caption).foregroundColor(Theme.text2)
                    if album.assetIDs.isEmpty {
                        Text("本局未拍摄影像").font(.caption).foregroundColor(Theme.text2)
                    } else {
                        Text("影像已加密存于本机，按时间戳归档。")
                            .font(.caption).foregroundColor(Theme.text2)
                    }
                    Spacer()
                }
                .padding(24)
            }
            .navigationTitle("相册详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
