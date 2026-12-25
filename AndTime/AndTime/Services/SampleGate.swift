import Foundation
import SwiftUI
import SwiftData
import UIKit

/// 一次性示例内容处理：首次尝试创建内容时提示一次，
/// 无论选择清空还是保留，之后都不再提示，示例也不会再次载入。
final class SampleGate: ObservableObject {
    static let shared = SampleGate()

    private var pending: (() -> Void)?

    func request(in context: ModelContext, _ action: @escaping () -> Void) {
        let metas = (try? context.fetch(FetchDescriptor<AppMeta>())) ?? []
        if let meta = metas.first, !meta.sampleHandled {
            pending = action
            presentNotice(in: context)
            return
        }
        Haptics.light()
        action()
    }

    func clear(in context: ModelContext) {
        let syncedIDs = ((try? context.fetch(FetchDescriptor<TimeEvent>())) ?? [])
            .compactMap { $0.calendarEventID }
        try? BackupManager.wipe(in: context)
        context.insert(AppMeta(hasSeenOnboarding: true, sampleHandled: true))
        try? context.save()
        Task {
            await LocalReminder.syncAll([])
            for id in syncedIDs { await CalendarSync.remove(identifier: id) }
        }
        finish(in: context)
    }

    func keep(in context: ModelContext) {
        finish(in: context)
    }

    private func finish(in context: ModelContext) {
        let metas = (try? context.fetch(FetchDescriptor<AppMeta>())) ?? []
        if let meta = metas.first {
            meta.sampleHandled = true
        } else {
            context.insert(AppMeta(hasSeenOnboarding: true, sampleHandled: true))
        }
        try? context.save()
        let action = pending
        pending = nil
        Haptics.light()
        if let action {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { action() }
        }
    }

    private func presentNotice(in context: ModelContext) {
        let alert = UIAlertController(
            title: "这些是小橙准备的示例",
            message: "里面有些示例，方便你先看看样子。只可以这样清空一次：清空后小橙不会再放示例进来，也不会再提醒；也可以留着直接开始。",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "清空示例，开始过日子", style: .default) { [weak self] _ in
            self?.clear(in: context)
        })
        alert.addAction(UIAlertAction(title: "留着示例，继续添加", style: .default) { [weak self] _ in
            self?.keep(in: context)
        })
        guard let top = Self.topViewController() else {
            keep(in: context)
            return
        }
        top.present(alert, animated: true)
    }

    private static func topViewController(from base: UIViewController? = nil) -> UIViewController? {
        let root = base ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })?.rootViewController
        if let nav = root as? UINavigationController {
            return topViewController(from: nav.visibleViewController)
        }
        if let tab = root as? UITabBarController {
            return topViewController(from: tab.selectedViewController)
        }
        if let presented = root?.presentedViewController {
            return topViewController(from: presented)
        }
        return root
    }
}
