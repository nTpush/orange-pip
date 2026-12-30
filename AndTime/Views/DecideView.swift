import SwiftUI
import SwiftData

struct DecideView: View {
    @Environment(\.modelContext) private var context
    @Query private var presets: [DecisionPreset]
    @Query(sort: \DecisionRecord.date, order: .reverse) private var history: [DecisionRecord]

    @State private var title = ""
    @State private var optionsText = ""
    @State private var result = ""
    @State private var isRolling = false
    @State private var rollingText = ""
    @State private var rollingExpression: Expression = .blank
    @State private var toastMessage = ""
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case title
        case options
    }

    private var optionList: [String] {
        optionsText.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 10) {
                        Text("决定")
                            .font(AppFont.round(32))
                            .foregroundStyle(Palette.text)
                        ExpressionView(expression: .confused, size: 34)
                        AccentDots()
                    }
                    Text("拿不定主意时，把选项交给小橙。")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.secondary)
                }
                .padding(.top, 6)

                if !presets.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("常问的小事")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(presets, id: \.id) { preset in
                                Button {
                                    title = preset.title
                                    optionsText = preset.options.joined(separator: "\n")
                                    result = ""
                                    focusedField = nil
                                    Haptics.light()
                                } label: {
                                    Text(preset.title)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(title == preset.title ? .white : Palette.text)
                                        .padding(.horizontal, 13).padding(.vertical, 8)
                                        .background(title == preset.title ? Palette.color("apricot") : Palette.surface)
                                        .clipShape(Capsule())
                                        .shadow(color: Color(hex: 0x1F2430, alpha: 0.04), radius: 5, y: 2)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                }

                VStack(alignment: .leading, spacing: 12) {
                    TextField("在纠结什么？", text: $title)
                        .font(.system(size: 16, weight: .medium))
                        .padding(14)
                        .background(Palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .focused($focusedField, equals: .title)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .options }
                    TextEditor(text: $optionsText)
                        .font(.system(size: 15))
                        .frame(minHeight: 150)
                        .padding(8)
                        .background(Palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .focused($focusedField, equals: .options)
                        .overlay(alignment: .topLeading) {
                            if optionsText.isEmpty {
                                Text("每行写一个选项")
                                    .font(.system(size: 15))
                                    .foregroundStyle(Palette.secondary.opacity(0.7))
                                    .padding(.horizontal, 22).padding(.top, 16)
                                    .allowsHitTesting(false)
                            }
                        }
                    Text("小橙看到了 \(optionList.count) 个选项")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.secondary)
                }

                if isRolling {
                    HStack(spacing: 14) {
                        ExpressionView(expression: rollingExpression, size: 48)
                        Text(rollingText.isEmpty ? "小橙在挑啦…" : rollingText)
                            .font(AppFont.round(18))
                            .foregroundStyle(Palette.color("apricot"))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .softCard(padding: 14)
                } else if !result.isEmpty {
                    VStack(spacing: 0) {
                        // 顶部彩带：彩屑 + 波浪绳，透明底素材铺满卡片上沿
                        Image("deco_confetti")
                            .resizable()
                            .scaledToFill()
                            .frame(height: 116)
                            .frame(maxWidth: .infinity)
                            .clipped()
                        VStack(spacing: 8) {
                            (
                                Text("抽到啦").foregroundStyle(Color(hex: 0xC0834A))
                                + Text("～").foregroundStyle(Color(hex: 0x5E90AE))
                            )
                            .font(AppFont.playful(18))
                            Text(result)
                                .font(AppFont.round(32))
                                .foregroundStyle(Color(hex: 0xD2705F))
                                .multilineTextAlignment(.center)
                            Text(title)
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.secondary)
                        }
                        .padding(.top, 26)
                        .padding(.horizontal, 22)
                        .padding(.bottom, 24)
                    }
                    .frame(maxWidth: .infinity)
                    .softCard(padding: 0)
                    .stickerTape(Palette.color("apricot"))
                    .transition(.scale.combined(with: .opacity))
                }

                Button {
                    roll()
                } label: {
                    Text("让小橙抽一个")
                        .font(AppFont.round(18))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(optionList.count > 1 ? Palette.color("apricot") : Palette.line)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .disabled(isRolling)
                .buttonStyle(.plain)

                if !history.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("一起决定过")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        ForEach(history.prefix(8), id: \.id) { record in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(record.title)
                                        .font(.system(size: 12))
                                        .foregroundStyle(Palette.secondary)
                                    Text(record.result)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(Palette.text)
                                }
                                Spacer()
                                Text(DateKit.shortDate(record.date))
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.secondary)
                            }
                            .softCard(padding: 13)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Palette.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.immediately)
        .toast(toastMessage)
        .navigationTitle("决定")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .keyboard) {
                HStack {
                    Spacer()
                    Button("完成") { focusedField = nil }
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Palette.color("ink"))
                }
            }
        }
    }

    private func roll() {
        let options = optionList
        guard !isRolling else { return }
        guard options.count > 1 else {
            Haptics.warning()
            toastMessage = "至少写两个选项，小橙才好抽哦"
            Task {
                try? await Task.sleep(nanoseconds: 1_600_000_000)
                if toastMessage == "至少写两个选项，小橙才好抽哦" { toastMessage = "" }
            }
            return
        }
        focusedField = nil
        isRolling = true
        Haptics.medium()
        Task {
            for _ in 0..<8 {
                try? await Task.sleep(nanoseconds: 220_000_000)
                await MainActor.run {
                    rollingText = options.randomElement() ?? ""
                    rollingExpression = .random
                }
            }
            let picked = options.randomElement() ?? ""
            await MainActor.run {
                result = picked
                isRolling = false
                rollingText = ""
                let record = DecisionRecord(title: title.isEmpty ? "未命名决定" : title, result: picked)
                context.insert(record)
                try? context.save()
                Haptics.success()
            }
        }
    }
}
