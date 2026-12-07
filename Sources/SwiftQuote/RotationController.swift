import AppKit

/// 轮播控制器：每个菜单栏块各自维护一个定时器，按设置的间隔在文字组中切换。
/// 自动切换走 `setTextLive`，不会把轮播内容写进历史。
@MainActor
final class RotationController {
    static let shared = RotationController()

    private let settings = AppSettings.shared
    private var timers: [UUID: Timer] = [:]
    /// 输入面板打开等场景下临时挂起对应块的定时器
    private var suspended: Set<UUID> = []

    private init() {
        settings.onRotationChange = { [weak self] block in self?.schedule(block) }
    }

    /// App 启动时调用，按已保存的配置开始计时。
    func start() {
        scheduleAll()
    }

    /// 手动切到下一条（菜单「下一条」/ 设置页按钮），并重新计时。
    func nextManually(block: BlockSettings) {
        advance(block)
        schedule(block)
    }

    /// 暂停 / 继续。
    func togglePause(block: BlockSettings) {
        guard block.rotationEnabled else { return }
        block.rotationPaused.toggle()
    }

    /// 输入面板打开期间暂停该块的自动切换，避免覆盖用户正在编辑的内容。
    func suspend(block: BlockSettings) {
        suspended.insert(block.id)
        cancel(block.id)
    }

    func resume(blockID: UUID) {
        suspended.remove(blockID)
        if let block = settings.blocks.first(where: { $0.id == blockID }) {
            schedule(block)
        }
    }

    /// 块增删或启动时调用：清理失效定时器并重排所有块。
    func scheduleAll() {
        let valid = Set(settings.blocks.map(\.id))
        for id in Array(timers.keys) where !valid.contains(id) {
            cancel(id)
        }
        for block in settings.blocks {
            schedule(block)
        }
    }

    private func schedule(_ block: BlockSettings) {
        cancel(block.id)
        guard !suspended.contains(block.id),
              !block.dateEnabled,
              block.rotationEnabled,
              !block.rotationPaused,
              block.activeRotationItems.count > 1 else { return }

        let timer = Timer(timeInterval: block.rotationInterval.seconds,
                          target: self,
                          selector: #selector(tick(_:)),
                          userInfo: block.id,
                          repeats: true)
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        timers[block.id] = timer
    }

    private func cancel(_ id: UUID) {
        timers[id]?.invalidate()
        timers[id] = nil
    }

    @objc private func tick(_ timer: Timer) {
        guard let id = timer.userInfo as? UUID,
              let block = settings.blocks.first(where: { $0.id == id }) else { return }
        // 用户正在设置页编辑正文或已切换为日期时间模式时跳过
        guard !block.isEditingText, !block.dateEnabled else { return }
        advance(block)
    }

    private func advance(_ block: BlockSettings) {
        let items = block.activeRotationItems
        guard items.count > 1 else { return }

        let nextIndex: Int
        switch block.rotationOrder {
        case .sequential:
            if let current = items.firstIndex(where: { $0.text == block.text }) {
                nextIndex = (current + 1) % items.count
            } else {
                nextIndex = 0
            }
        case .random:
            let candidates = items.indices.filter { items[$0].text != block.text }
            nextIndex = candidates.randomElement() ?? items.indices.randomElement()!
        }

        block.setTextLive(items[nextIndex].text)
    }
}

/// 所有日期块共用一个时钟；分钟格式只在跨分钟时格式化。
@MainActor
final class DateTextController: NSObject {
    static let shared = DateTextController()

    private let settings = AppSettings.shared
    private var timer: Timer?
    private var secondBlocks: [BlockSettings] = []
    private var minuteBlocks: [BlockSettings] = []
    private var nextMinute = Date.distantPast
    private lazy var observeClockChanges: Void = {
        let center = NotificationCenter.default
        let changes: [Notification.Name] = [
            NSLocale.currentLocaleDidChangeNotification, .NSSystemTimeZoneDidChange, .NSSystemClockDidChange,
        ]
        for name in changes {
            center.addObserver(self, selector: #selector(clockChanged), name: name, object: nil)
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(clockChanged), name: NSWorkspace.didWakeNotification, object: nil)
    }()

    private override init() {
        super.init()
        settings.onDateChange = { [weak self] block in self?.schedule(changed: block) }
    }

    func schedule() { schedule(at: .now) }

    private func schedule(changed block: BlockSettings) {
        secondBlocks.removeAll { $0 === block }
        minuteBlocks.removeAll { $0 === block }
        let now = Date()
        addDateBlock(block, at: now)
        scheduleTimer(at: now)
    }

    private func schedule(at now: Date) {
        secondBlocks.removeAll()
        minuteBlocks.removeAll()
        for block in settings.blocks { addDateBlock(block, at: now) }
        scheduleTimer(at: now)
    }

    private func addDateBlock(_ block: BlockSettings, at now: Date) {
        guard block.dateEnabled else { return }
        if Self.needsSecondUpdates(block.datePattern) {
            secondBlocks.append(block)
        } else {
            minuteBlocks.append(block)
        }
        refresh(block, at: now)
    }

    private func scheduleTimer(at now: Date) {
        let interval: TimeInterval = secondBlocks.isEmpty ? 60 : 1
        if secondBlocks.isEmpty && minuteBlocks.isEmpty {
            if timer != nil { BlockSettings.clearSharedDateFormatters() }
            timer?.invalidate()
            timer = nil
            return
        }
        _ = observeClockChanges
        guard timer?.timeInterval != interval else { return }
        timer?.invalidate()
        nextMinute = Self.minuteEnd(after: now)
        let nextTick = interval == 60 ? nextMinute
            : Date(timeIntervalSinceReferenceDate: floor(now.timeIntervalSinceReferenceDate) + 1)
        let timer = Timer(fireAt: nextTick, interval: interval, target: self,
                          selector: #selector(tick), userInfo: nil, repeats: true)
        timer.tolerance = interval == 60 ? 0.25 : 0.05
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private static func minuteEnd(after date: Date) -> Date {
        Calendar.current.dateInterval(of: .minute, for: date)?.end ?? date.addingTimeInterval(60)
    }

    /// 仅已知不会在分钟内变化的 TR35 字段走慢速时钟，未知字段保守地按秒更新。
    static func needsSecondUpdates(_ pattern: String) -> Bool {
        var quoted = false
        for scalar in pattern.unicodeScalars {
            switch scalar {
            case "'": quoted.toggle()
            case "G", "y", "Y", "u", "U", "r", "Q", "q", "M", "L", "l", "w", "W",
                 "d", "D", "F", "g", "E", "e", "c", "a", "h", "H", "K", "k", "m",
                 "z", "Z", "O", "v", "V", "X", "x": break
            case "A"..."Z", "a"..."z":
                if !quoted { return true }
            default: break
            }
        }
        return false
    }

    @objc private nonisolated func clockChanged() {
        Task { @MainActor in
            guard timer != nil else { return }
            timer?.invalidate()
            timer = nil
            BlockSettings.clearSharedDateFormatters()
            for block in secondBlocks { block.invalidateDateFormatter() }
            for block in minuteBlocks { block.invalidateDateFormatter() }
            schedule()
        }
    }

    @objc private func tick() {
        let now = Date()
        for block in secondBlocks { refresh(block, at: now) }
        guard !minuteBlocks.isEmpty, now >= nextMinute else { return }
        for block in minuteBlocks { refresh(block, at: now) }
        nextMinute = Self.minuteEnd(after: now)
    }

    private func refresh(_ block: BlockSettings, at date: Date) {
        if block.updateDateText(at: date) { settings.onDisplayChange?(block) }
    }
}
