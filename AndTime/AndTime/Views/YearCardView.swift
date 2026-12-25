import SwiftUI
import SwiftData
import UIKit
import Photos

struct YearCardView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var events: [TimeEvent]
    @Query private var days: [PlanDay]
    @Query private var metaItems: [AppMeta]

    @State private var isSaving = false
    @State private var justSaved = false
    @State private var saveFailed = false
    @State private var permissionDenied = false

    private var companionDays: Int {
        guard let first = metaItems.first else { return 1 }
        return max(1, DateKit.daysBetween(first.firstLaunchDate, Date()) + 1)
    }

    private var dayColors: [String: String] {
        var map: [String: String] = [:]
        for e in events { map[DateKit.key(e.date)] = e.colorName }
        for d in days where d.isAllDone {
            let k = DateKit.key(d.date)
            if map[k] == nil { map[k] = "moss" }
        }
        return map
    }

    private var lastYearToday: [TimeEvent] {
        let cal = Calendar.current
        let m = cal.component(.month, from: Date())
        let d = cal.component(.day, from: Date())
        return events.filter { e in
            e.daysFromToday <= -365 &&
            cal.component(.month, from: e.date) == m &&
            cal.component(.day, from: e.date) == d
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            (
                                Text("年度").foregroundStyle(Palette.text)
                                + Text("色卡").foregroundStyle(Palette.complement)
                            )
                            .font(AppFont.round(30))
                            ExpressionView(expression: .star, size: 32)
                            AccentDots(color: Palette.complementSoft)
                        }
                        Text("这是和小橙一起走过的一整年，可以保存到相册。")
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.secondary)
                    }

                    YearPoster(dayColors: dayColors, companionDays: companionDays)
                        .softCard(padding: 18)

                    Button {
                        savePoster()
                    } label: {
                        HStack(spacing: 8) {
                            if isSaving {
                                ProgressView().tint(.white)
                                Text("正在保存…")
                            } else if justSaved {
                                Image(systemName: "checkmark.circle.fill")
                                Text("已保存到相册")
                            } else {
                                Image(systemName: "square.and.arrow.down")
                                Text("保存到相册")
                            }
                        }
                        .font(.system(size: 15, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(justSaved ? Palette.color("moss") : Palette.color("ink"))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving)
                    .animation(.easeInOut(duration: 0.2), value: justSaved)
                    .animation(.easeInOut(duration: 0.2), value: isSaving)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("去年的今天")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        if lastYearToday.isEmpty {
                            Text("去年这天还没有记录")
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.secondary)
                                .softCard(padding: 14)
                        } else {
                            ForEach(lastYearToday, id: \.id) { item in
                                HStack(spacing: 12) {
                                    DoodleStarView(color: Palette.color(item.colorName), size: 15)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Palette.text)
                                        Text(DateKit.cnDate(item.date))
                                            .font(.system(size: 11))
                                            .foregroundStyle(Palette.secondary)
                                    }
                                }
                                .softCard(padding: 14)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(Palette.background.ignoresSafeArea())
            .navigationTitle("年度色卡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("关闭") { dismiss() } }
            }
            .alert("没能保存到相册", isPresented: $saveFailed) {
                Button("知道了", role: .cancel) { }
            } message: {
                Text("这次没有写入成功，请稍后再试一次。")
            }
            .alert("需要相册权限", isPresented: $permissionDenied) {
                Button("知道了", role: .cancel) { }
            } message: {
                Text("请到系统「设置 › 隐私与安全性 › 照片」里，允许「小橙搭子」添加照片后再试。")
            }
        }
    }

    /// 把年度色卡渲染成图片，直接写入系统相册（仅添加，不读取相册）
    private func savePoster() {
        guard !isSaving else { return }
        Haptics.medium()
        isSaving = true
        justSaved = false

        let poster = YearPoster(dayColors: dayColors, companionDays: companionDays)
            .padding(24)
            .background(Palette.surface)
        let renderer = ImageRenderer(content: poster)
        renderer.scale = UIScreen.main.scale
        guard let image = renderer.uiImage else {
            isSaving = false
            saveFailed = true
            return
        }

        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                await MainActor.run {
                    isSaving = false
                    permissionDenied = true
                }
                return
            }
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    PHAssetChangeRequest.creationRequestForAsset(from: image)
                }
                await MainActor.run {
                    isSaving = false
                    Haptics.success()
                    justSaved = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                        justSaved = false
                    }
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    saveFailed = true
                }
            }
        }
    }
}

private struct YearPoster: View {
    let dayColors: [String: String]
    let companionDays: Int

    private var cells: [(String, String?)] {
        let today = DateKit.dayStart(Date())
        return (0..<364).reversed().map { offset in
            let d = DateKit.addDays(-offset, to: today)
            let key = DateKit.key(d)
            return (key, dayColors[key])
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("和小橙的一年")
                        .font(AppFont.round(23))
                        .foregroundStyle(Palette.text)
                    Text("一起走过 \(companionDays) 天")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.secondary)
                }
                Spacer()
                Text("365 DAYS")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Palette.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 13), spacing: 5) {
                ForEach(cells, id: \.0) { key, colorName in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(colorName == nil ? Palette.subtle : Palette.color(colorName!))
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            HStack(spacing: 12) {
                ForEach(["ink", "mist", "apricot", "moss", "coral"], id: \.self) { name in
                    Circle().fill(Palette.color(name)).frame(width: 8, height: 8)
                }
                Text("有颜色的格子，就是有记录的日子")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.secondary)
            }
        }
    }
}
