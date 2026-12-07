import Foundation

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case system, chinese, english
    var id: String { rawValue }
}

/// 界面多语言文案（中文 / English）
struct L {
    let isChinese: Bool

    private func t(_ zh: String, _ en: String) -> String { isChinese ? zh : en }

    // MARK: 菜单栏菜单
    var menuInput: String   { t("输入…", "Input…") }
    var menuDateFormat: String { t("日期格式…", "Date Format…") }
    var menuSettings: String { t("设置…", "Settings…") }
    var menuQuit: String    { t("退出", "Quit") }
    var trackHistory: String { t("跟踪历史", "Track History") }
    var historyHeader: String { t("历史", "History") }
    var clearHistory: String { t("清除历史", "Clear History") }
    var statusItemToolTip: String {
        t("SwiftQuote：左键打开菜单，右键编辑文字",
          "SwiftQuote — left-click for menu, right-click to edit")
    }
    var statusItemCalendarToolTip: String {
        t("SwiftQuote：左键打开日历，右键打开菜单",
          "SwiftQuote — left-click opens Calendar, right-click opens the menu")
    }

    // MARK: 输入面板
    var inputPlaceholder: String { t("输入内容，回车确认", "Type and press Return") }

    // MARK: 设置导航
    var appSettings: String { t("应用设置", "App Settings") }
    var tabGeneral: String { t("通用", "General") }
    var tabBlocks: String { t("菜单栏块", "Menu Bar Blocks") }
    var tabStyle: String { t("样式", "Style") }
    var tabColors: String  { t("颜色", "Colors") }
    var tabHistory: String { t("历史记录", "History") }

    // MARK: 菜单栏块
    var addBlock: String    { t("添加块", "Add Block") }
    var deleteBlock: String { t("删除块", "Delete Block") }
    var newBlockText: String { t("新块", "New") }
    var blockActions: String { t("块操作", "Block Actions") }
    var blockSection: String { t("块设置分类", "Block Settings Category") }
    func blockTitle(_ number: Int) -> String { t("菜单栏块 \(number)", "Menu Bar Block \(number)") }
    var deleteBlockConfirmTitle: String { t("删除菜单栏块？", "Delete Menu Bar Block?") }
    func deleteBlockConfirmMessage(_ name: String) -> String {
        t("「\(name)」及其设置、轮播和历史将被删除。", "“\(name)” and its settings, rotation items, and history will be deleted.")
    }
    var blocksPositionHint: String {
        t("在菜单栏按住 ⌘ 拖动即可调整位置。", "Hold ⌘ and drag in the menu bar to move this block.")
    }

    // MARK: 块的内容和样式
    var groupText: String   { t("文字", "Text") }
    var displayMode: String { t("显示内容", "Display") }
    var content: String     { t("内容", "Content") }
    var groupAffixes: String { t("前缀与后缀", "Prefix & Suffix") }
    var groupInteraction: String { t("点击行为", "Click Behavior") }
    var groupTypography: String { t("排版", "Typography") }
    var prefix: String      { t("前缀", "Prefix") }
    var suffix: String      { t("后缀", "Suffix") }
    var fontFamily: String  { t("字体", "Font") }
    var systemDefault: String { t("系统默认", "System Default") }
    var fontWeight: String  { t("字重", "Weight") }
    var tracking: String    { t("字距", "Tracking") }
    var fontSize: String    { t("文字大小", "Font Size") }
    var maxWidth: String    { t("最大宽度", "Max Width") }

    // MARK: 动态日期时间
    var groupDateTime: String { t("日期与时间", "Date & Time") }
    var commonDateFormats: String { t("常用格式", "Common Formats") }
    var dateFormat: String { t("格式", "Format") }
    var dateLanguage: String { t("日期语言", "Date Language") }
    var dateFormatPlaceholder: String { "MM-dd[EEE]HH:mm" }
    var dateFormatHint: String {
        t("使用 Unicode TR35 日期格式，例如 MM-dd[EEE]HH:mm；日期语言可独立选择，时区跟随系统，字面字母可用单引号转义。",
          "Uses Unicode TR35 date patterns (e.g. MM-dd[EEE]HH:mm). Date language is independent of the app language; time zone follows the system. Quote literal letters with single quotes.")
    }
    var dateScreenshotPreset: String { t("截图格式 ", "Screenshot Format ") }
    var preview: String { t("预览", "Preview") }
    var noPreview: String { t("没有显示内容", "Nothing to display") }
    var calendarOnLeftClick: String { t("左键打开系统日历", "Left-click Opens Calendar") }
    var calendarClickHint: String {
        t("开启后：左键点击该块打开系统日历，右键打开应用菜单；关闭后恢复左键菜单、右键编辑。",
          "When on: left-click opens Calendar and right-click opens the app menu. When off: left-click opens the menu and right-click edits.")
    }
    var rotationDisabledByDate: String {
        t("日期与时间模式下轮播暂停。在「内容」切回「文字」即可继续。",
          "Rotation is paused in Date & Time mode. Choose Text in Content to use it again.")
    }
    var dateHistoryHint: String {
        t("在「内容」切回「文字」后即可应用历史记录。", "Choose Text in Content to apply history entries.")
    }
    var generalSettingsHint: String { t("设置 SwiftQuote 的外观、界面语言和启动方式。",
                                       "Choose how SwiftQuote looks and starts.") }
    var groupAppearance: String { t("主题", "Appearance") }
    var groupAppearanceAndLanguage: String { t("外观与语言", "Appearance & Language") }
    var appearanceSystem: String { t("跟随系统", "System") }
    var appearanceLight: String  { t("浅色", "Light") }
    var appearanceDark: String   { t("深色", "Dark") }
    var interfaceLanguage: String { t("界面语言", "Interface Language") }
    var languageSystem: String  { t("跟随系统", "System") }
    var groupStartup: String  { t("启动", "Startup") }
    var launchAtLogin: String { t("开机自启", "Launch at Login") }
    var launchAtLoginUnavailable: String { t("需以打包的 App 形式运行才可用", "Requires running as a bundled app") }
    var loginItemRequiresApproval: String {
        t("需要在系统设置的「登录项」中允许", "Allow it in System Settings > Login Items")
    }
    var loginItemNotFound: String {
        t("未找到登录项，请重新安装 App", "Login item not found; reinstall the app")
    }
    var openLoginItems: String {
        t("打开登录项设置", "Open Login Items Settings")
    }
    var refreshStatus: String { t("刷新状态", "Refresh Status") }
    var loginStatusEnabled: String { t("已启用", "Enabled") }
    var loginStatusRequiresApproval: String { t("待批准", "Pending Approval") }
    var loginStatusNotFound: String { t("未找到", "Not Found") }
    var loginStatusNotRegistered: String { t("未启用", "Not Enabled") }
    var loginStatusUnavailable: String { t("不可用", "Unavailable") }
    var loginStatusFailed: String { t("失败", "Failed") }

    // MARK: 备份与恢复
    var groupBackup: String { t("备份与恢复", "Backup & Restore") }
    var exportSettings: String { t("导出设置…", "Export Settings…") }
    var importSettings: String { t("导入设置…", "Import Settings…") }
    var resetSettings: String { t("恢复默认…", "Reset to Default…") }
    var cancel: String { t("取消", "Cancel") }
    var ok: String { t("好", "OK") }
    func dataVersion(_ version: Int) -> String {
        t("数据版本 \(version)", "Data Version \(version)")
    }
    var legacyDataVersion: String { t("旧格式（无版本号）", "Legacy (no version)") }
    var backupHint: String {
        t("JSON 备份包含所有菜单栏块及外观/语言设置；开机自启在可用时会随备份恢复。导入会替换当前全部设置。",
          "JSON backups include all menu bar blocks plus appearance/language. Launch at Login is restored when available. Import replaces all current settings.")
    }
    var resetHint: String {
        t("将清除所有块和应用偏好设置。系统的开机自启状态会保留。",
          "Clears all blocks and app preferences. The system Launch at Login setting is kept.")
    }
    var exportDoneTitle: String { t("已导出设置", "Settings Exported") }
    func exportDoneMessage(_ filename: String) -> String {
        t("已保存到 \(filename)。", "Saved to \(filename).")
    }
    var exportFailedTitle: String { t("导出失败", "Export Failed") }
    var importFailedTitle: String { t("导入失败", "Import Failed") }
    var importInvalidFile: String {
        t("无法读取该文件，请确认它是 SwiftQuote 导出的 JSON 备份。",
          "Could not read this file. Make sure it is a SwiftQuote JSON backup.")
    }
    var importConfirmTitle: String { t("导入设置？", "Import Settings?") }
    func importConfirmMessage(_ count: Int, _ version: String) -> String {
        t("将导入 \(count) 个菜单栏块，并替换当前全部设置。\n数据版本：\(version)\n此操作不可撤销。",
          "This will import \(count) menu bar block(s) and replace all current settings.\nData version: \(version)\nThis cannot be undone.")
    }
    func importDropped(_ count: Int) -> String {
        t("已丢弃 \(count) 个无法识别的块。",
          "\(count) unrecognized block(s) discarded.")
    }
    func importFutureVersion(_ file: Int, _ current: Int) -> String {
        t("文件版本 \(file) 高于当前支持的 \(current)，未知或不支持的字段会被忽略。",
          "File version \(file) is newer than supported version \(current); unknown or unsupported fields will be ignored.")
    }
    var importDoneTitle: String { t("已导入设置", "Settings Imported") }
    func importDoneMessage(_ count: Int) -> String {
        t("已导入 \(count) 个菜单栏块。", "Imported \(count) menu bar block(s).")
    }
    var resetConfirmTitle: String { t("恢复默认设置？", "Reset to Defaults?") }
    var resetConfirmMessage: String {
        t("将删除所有菜单栏块、颜色、历史、轮播和日期设置，并恢复默认。\n不会修改系统「开机自启」状态。\n此操作不可撤销。",
          "This will delete all blocks, colors, history, rotation, and date settings and restore defaults.\nLaunch at Login is not changed.\nThis cannot be undone.")
    }
    var resetConfirmButton: String { t("恢复默认", "Reset") }
    var resetDoneTitle: String { t("已恢复默认", "Reset Complete") }
    var resetDoneMessage: String { t("所有设置已恢复默认。", "All settings have been reset to defaults.") }

    var menuAbout: String     { t("关于", "About") }
    var menuRestart: String   { t("重启", "Restart") }
    var aboutTitle: String    { t("关于 SwiftQuote", "About SwiftQuote") }
    var aboutDescription: String { t("轻量级 macOS 菜单栏自定义文字应用", "A lightweight macOS menu bar custom text app") }
    func aboutVersion(_ v: String, _ b: String) -> String {
        t("版本 \(v) (\(b))", "Version \(v) (\(b))")
    }
    let repositoryURL = "https://github.com/whynbnb/SwiftQuote"
    var groupPresets: String { t("预设", "Presets") }
    var choosePreset: String { t("选择预设", "Choose a Preset") }
    var apply: String       { t("应用", "Apply") }

    // MARK: 颜色设置
    var monochromeEmoji: String { t("单色 Emoji", "Monochrome Emoji") }
    var monochromeEmojiHint: String {
        t("让此块的 Emoji 跟随文字配色。", "Use this block’s text colors for emoji.")
    }
    var addColor: String { t("添加颜色", "Add Color") }
    var deleteColor: String { t("移除颜色", "Remove Color") }
    var adaptiveColors: String { t("根据菜单栏深浅切换配色", "Match Menu Bar Appearance") }
    var editPalette: String { t("编辑配色", "Edit Palette") }
    var lightBarColors: String { t("浅色菜单栏", "Light Menu Bar") }
    var darkBarColors: String  { t("深色菜单栏", "Dark Menu Bar") }
    var resetColors: String { t("恢复默认颜色", "Reset Colors") }
    var colorsHint: String {
        t("颜色依次循环应用到每个字符；拖动可排序。对比度按黑/白菜单栏背景估算。",
          "Colors cycle through characters; drag to reorder. Contrast is estimated against black/white menu bar backgrounds.")
    }
    var whiteColor: String { t("白色", "white") }
    var blackColor: String { t("黑色", "black") }
    func contrastWarning(_ ratio: Double, _ threshold: Double,
                         _ count: Int, _ suggestion: String) -> String {
        let countText = count > 1 ? (isChinese ? "（\(count) 个颜色）" : " (\(count) colors)") : ""
        return t("对比度 \(String(format: "%.1f", ratio)):1，低于 \(String(format: "%.1f", threshold)):1\(countText)；建议改用\(suggestion)文字。",
                 "Contrast \(String(format: "%.1f", ratio)):1, below \(String(format: "%.1f", threshold)):1\(countText); use \(suggestion) text.")
    }
    func contrastOK(_ ratio: Double, _ threshold: Double) -> String {
        t("对比度 \(String(format: "%.1f", ratio)):1（建议 ≥\(String(format: "%.1f", threshold)):1）",
          "Contrast \(String(format: "%.1f", ratio)):1 (≥\(String(format: "%.1f", threshold)):1 recommended)")
    }

    // MARK: 历史记录
    var clearAll: String  { t("清空全部", "Clear All") }
    var noHistory: String { t("暂无历史记录", "No history yet") }
    var current: String   { t("当前", "Current") }
    var savedText: String { t("保留的文字", "Saved Text") }
    var clearHistoryConfirmTitle: String { t("清空历史记录？", "Clear History?") }
    var clearHistoryConfirmMessage: String {
        t("将删除此块的所有历史记录，包括收藏。", "This removes all history for this block, including pinned entries.")
    }
    var deleteHistoryItem: String { t("删除该记录", "Delete") }
    var historyLimit: String { t("保留条数", "History Limit") }
    var searchHistory: String { t("搜索历史", "Search History") }
    var clearSearch: String { t("清除搜索", "Clear Search") }
    var noSearchResults: String { t("没有匹配的历史记录", "No matching history") }
    var pin: String { t("收藏并置顶", "Pin to Top") }
    var unpin: String { t("取消收藏", "Unpin") }
    var historyHint: String {
        t("收藏项固定在最前、不会被自动清理，也不占用保留条数；应用历史时会一并恢复前缀和后缀。",
          "Pinned entries stay at the top, are never auto-removed, and do not count toward the limit. Applying history restores its prefix and suffix.")
    }

    // MARK: 轮播
    var tabRotation: String { t("轮播", "Rotation") }
    var rotationEnabled: String { t("启用轮播", "Enable Rotation") }
    var rotationInterval: String { t("切换间隔", "Interval") }
    var rotationOrder: String { t("顺序", "Order") }
    var rotationSequential: String { t("顺序", "Sequential") }
    var rotationRandom: String { t("随机", "Random") }
    var rotationAddCurrent: String { t("添加当前", "Add Current") }
    var rotationAddItem: String { t("添加条目", "Add Item") }
    var rotationItemsTitle: String { t("轮播条目", "Rotation Items") }
    var deleteRotationItem: String { t("移除条目", "Remove Item") }
    var dragToReorder: String { t("拖动可排序", "Drag to reorder") }
    var rotationItemPlaceholder: String { t("文字", "Text") }
    var rotationEmpty: String {
        t("暂无轮播条目", "No rotation items yet")
    }
    var rotationNeedsTwo: String {
        t("至少需要 2 条非空文字才会开始轮播",
          "Add at least two non-empty items to start rotating.")
    }
    var menuNextItem: String { t("下一条", "Next") }
    var menuPauseRotation: String { t("暂停轮播", "Pause Rotation") }
    var menuResumeRotation: String { t("继续轮播", "Resume Rotation") }
}
