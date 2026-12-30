import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct JSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var metaItems: [AppMeta]

    @State private var showExport = false
    @State private var showImport = false
    @State private var exportDoc = JSONDocument()
    @State private var statusMessage = ""
    @State private var showEraseConfirm = false
    @State private var authorized = false
    @State private var calendarAuthorized = false
    @State private var showOnboarding = false
    @AppStorage("companion.showSnow") private var showSnow = true

    private var snowBinding: Binding<Bool> {
        Binding(get: { showSnow }, set: { showSnow = $0; notifyCompanion() })
    }
    private func notifyCompanion() {
        NotificationCenter.default.post(name: .companionPrefsChanged, object: nil)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("小橙只住在本机", systemImage: "shield.checkered")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.color("moss"))
                        Text("不联网、不登录，你的日子、安排、决定和 10 公里，都留在这台设备上。")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.secondary)
                    }
                    .padding(.vertical, 6)
                }

                Section("把小橙的记事本带走") {
                    Button {
                        do {
                            exportDoc = JSONDocument(data: try BackupManager.exportData(context))
                            if let first = metaItems.first { first.lastBackupDate = Date(); try context.save() }
                            showExport = true
                        } catch {
                            statusMessage = "导出失败"
                        }
                    } label: {
                        Label("导出备份文件", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showImport = true
                    } label: {
                        Label("从备份恢复", systemImage: "square.and.arrow.down")
                    }
                    if let last = metaItems.first?.lastBackupDate {
                        Text("上次备份：\(DateKit.cnDate(last)) \(DateKit.time(last))")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.secondary)
                    }
                }

                Section("小橙提醒") {
                    HStack {
                        Label("通知授权状态", systemImage: "bell.badge")
                        Spacer()
                        Text(authorized ? "已允许" : "未开启")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.secondary)
                    }
                    Button {
                        Task {
                            let ok = await LocalReminder.requestAuthorization()
                            authorized = ok
                            if ok {
                                let events = (try? context.fetch(FetchDescriptor<TimeEvent>())) ?? []
                                await LocalReminder.syncAll(events)
                            }
                        }
                    } label: {
                        Label("开启本地提醒", systemImage: "bell")
                    }
                }

                Section("系统日历") {
                    HStack {
                        Label("日历授权状态", systemImage: "calendar.badge.clock")
                        Spacer()
                        Text(calendarAuthorized ? "已允许" : "未开启")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.secondary)
                    }
                    Button {
                        Task {
                            let ok = await CalendarSync.requestAccess()
                            calendarAuthorized = ok
                            guard ok else { statusMessage = "日历未授权"; return }
                            let events = (try? context.fetch(FetchDescriptor<TimeEvent>())) ?? []
                            for item in events where item.syncToCalendar {
                                await CalendarSync.sync(item)
                            }
                            try? context.save()
                            statusMessage = "已同步到系统日历"
                        }
                    } label: {
                        Label("同步已开启的事件", systemImage: "calendar.badge.plus")
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showEraseConfirm = true
                    } label: {
                        Label("抹除全部本地数据", systemImage: "trash")
                    }
                } footer: {
                    Text("清空后会得到完全空白的 App，示例数据不会再次载入。抹除前建议先导出 JSON 备份。")
                }

                Section("一点小氛围") {
                    Toggle("窗外闪着小雪花", isOn: snowBinding)
                }

                Section("和小橙一起用") {
                    Button {
                        showOnboarding = true
                    } label: {
                        Label("看看小橙怎么用", systemImage: "questionmark.circle")
                    }
                }

                Section("法律与支持") {
                    NavigationLink { PrivacyPolicyView() } label: {
                        Label("隐私政策", systemImage: "hand.raised")
                    }
                    NavigationLink { TermsView() } label: {
                        Label("使用条款", systemImage: "doc.text")
                    }
                    NavigationLink { AboutView() } label: {
                        Label("关于与支持", systemImage: "info.circle")
                    }
                }

                Section {
                    HStack(spacing: 10) {
                        ExpressionView(expression: .grin, size: 30)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("小橙搭子")
                                .font(AppFont.round(16))
                            Text("一起过日子，一起决定，一起跑步。")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.secondary)
                        }
                        Spacer()
                        Text("v1.0 · 离线版")
                            .foregroundStyle(Palette.secondary)
                    }
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(isPresented: $showOnboarding) { OnboardingView() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("关闭") { dismiss() } }
            }
            .task {
                authorized = await LocalReminder.authorizationStatus() == .authorized
                calendarAuthorized = CalendarSync.isAuthorized
            }
            .fileExporter(isPresented: $showExport, document: exportDoc,
                          contentType: .json, defaultFilename: BackupManager.fileName) { result in
                statusMessage = (try? result.get()) != nil ? "备份好啦" : "导出失败"
            }
            .fileImporter(isPresented: $showImport, allowedContentTypes: [.json]) { result in
                guard let url = try? result.get() else { statusMessage = "读取失败"; return }
                guard url.startAccessingSecurityScopedResource() else { statusMessage = "读取失败"; return }
                defer { url.stopAccessingSecurityScopedResource() }
                do {
                    let data = try Data(contentsOf: url)
                    try BackupManager.importData(data, into: context)
                    let events = (try? context.fetch(FetchDescriptor<TimeEvent>())) ?? []
                    Task { await LocalReminder.syncAll(events) }
                    statusMessage = "已恢复备份"
                } catch {
                    statusMessage = "备份格式无效"
                }
            }
            .alert("确认抹除全部数据？", isPresented: $showEraseConfirm) {
                Button("取消", role: .cancel) {}
                Button("抹除", role: .destructive) {
                    let syncedIDs = ((try? context.fetch(FetchDescriptor<TimeEvent>())) ?? [])
                        .compactMap { $0.calendarEventID }
                    try? BackupManager.wipe(in: context)
                    context.insert(AppMeta(hasSeenOnboarding: true, sampleHandled: true))
                    try? context.save()
                    Task {
                        await LocalReminder.syncAll([])
                        for id in syncedIDs { await CalendarSync.remove(identifier: id) }
                    }
                    statusMessage = "已清空，回到空白状态"
                }
            } message: {
                Text("所有事件、胶囊、安排、决定、跑步记录及示例数据都会从本机删除，且无法撤销。系统日历中由本 App 写入的日程也会一并移除。")
            }
            .overlay(alignment: .bottom) {
                if !statusMessage.isEmpty {
                    Text(statusMessage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(Palette.text.opacity(0.85))
                        .clipShape(Capsule())
                        .padding(.bottom, 24)
                        .task {
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            statusMessage = ""
                        }
                }
            }
        }
    }
}
