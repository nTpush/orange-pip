import SwiftUI
import SwiftData

struct CapsuleView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \TimeCapsule.unlockDate) private var capsules: [TimeCapsule]

    @State private var showCompose = false
    @State private var selected: TimeCapsule?

    private var locked: [TimeCapsule] { capsules.filter { !$0.isUnlocked } }
    private var opened: [TimeCapsule] { capsules.filter { $0.isUnlocked } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            (
                                Text("时间").foregroundStyle(Palette.text)
                                + Text("胶囊").foregroundStyle(Palette.complement)
                            )
                            .font(AppFont.round(30))
                            ExpressionView(expression: .surprised, size: 32)
                            AccentDots(color: Palette.complementSoft)
                        }
                        Text("写给未来的自己，到期那天小橙再帮你拆开。")
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.secondary)
                    }
                    capsuleSection(title: "小橙替你收着", items: locked, isLocked: true)
                    capsuleSection(title: "可以拆开啦", items: opened, isLocked: false)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(Palette.background.ignoresSafeArea())
            .navigationTitle("时间胶囊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 10) {
                        Button("关闭") { dismiss() }
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Palette.secondary)
                        Button {
                            Haptics.light()
                            SampleGate.shared.request(in: context) { showCompose = true }
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(Palette.hero)
                                .clipShape(Circle())
                        }
                    }
                }
            }
            .sheet(isPresented: $showCompose) { CapsuleComposeView() }
            .sheet(isPresented: Binding(get: { selected != nil }, set: { if !$0 { selected = nil } })) {
                if let item = selected { CapsuleDetailView(capsule: item) }
            }
        }
    }

    private func capsuleSection(title: String, items: [TimeCapsule], isLocked: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Palette.text)
            if items.isEmpty {
                Text(isLocked ? "还没有交给小橙收着的话" : "还没有到期的信")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.secondary)
            } else {
                ForEach(items, id: \.id) { capsule in
                    Button {
                        Haptics.light()
                        selected = capsule
                    } label: {
                        HStack(spacing: 14) {
                            ExpressionBadge(expression: isLocked ? .shy : .grin,
                                            tint: Palette.color(isLocked ? "mist" : "moss"), size: 40)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(capsule.title)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Palette.text)
                                Text(DateKit.cnDate(capsule.unlockDate))
                                    .font(.system(size: 12))
                                    .foregroundStyle(Palette.secondary)
                            }
                            Spacer()
                            if isLocked {
                                Text("\(max(0, DateKit.daysBetween(Date(), capsule.unlockDate))) 天后")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Palette.color("mist"))
                            }
                        }
                        .softCard(padding: 14)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct CapsuleComposeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var bodyText = ""
    @State private var unlockDate = Calendar.current.date(byAdding: .year, value: 1, to: Date()) ?? Date()

    var body: some View {
        NavigationStack {
            Form {
                Section("这封信") {
                    TextField("标题", text: $title)
                    DatePicker("解锁日期", selection: $unlockDate, displayedComponents: .date)
                }
                Section("想对未来的自己说") {
                    TextEditor(text: $bodyText)
                        .frame(minHeight: 180)
                        .font(.system(size: 15))
                }
            }
            .navigationTitle("新建时间胶囊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("封存") {
                        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        context.insert(TimeCapsule(title: title.trimmingCharacters(in: .whitespaces),
                                                   body: bodyText, unlockDate: unlockDate))
                        try? context.save()
                        Haptics.success()
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

private struct CapsuleDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let capsule: TimeCapsule

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(capsule.title)
                        .font(AppFont.round(27))
                        .foregroundStyle(Palette.text)
                    Text(capsule.isUnlocked ? "小橙在 \(DateKit.cnDate(capsule.unlockDate)) 拆开" : "\(DateKit.cnDate(capsule.unlockDate)) 才能拆开")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.secondary)

                    if capsule.isUnlocked {
                        Text(capsule.body)
                            .font(.system(size: 16))
                            .lineSpacing(7)
                            .foregroundStyle(Palette.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .softCard(padding: 20)
                    } else {
                        VStack(spacing: 14) {
                            ExpressionView(expression: .shy, size: 66)
                            Text("还有 \(max(0, DateKit.daysBetween(Date(), capsule.unlockDate))) 天")
                                .font(AppFont.round(30))
                                .foregroundStyle(Palette.color("mist"))
                            Text("小橙先替你收好，到期再一起看")
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 48)
                        .softCard(padding: 20)
                    }
                }
                .padding(20)
            }
            .background(Palette.background.ignoresSafeArea())
            .navigationTitle("时间胶囊")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if capsule.isUnlocked && capsule.openedAt == nil {
                    capsule.openedAt = Date()
                    try? context.save()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("关闭") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        context.delete(capsule)
                        try? context.save()
                        dismiss()
                    } label: { Image(systemName: "trash") }
                }
            }
        }
    }
}
