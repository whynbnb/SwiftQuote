import AppKit
import SwiftUI

struct BlockSettingsEditor: View {
    @EnvironmentObject private var settings: AppSettings
    let block: BlockSettings
    let number: Int
    @ObservedObject var navigation: SettingsNavigation
    let deleteBlock: () -> Void
    @State private var editingDarkPalette: Bool?

    var body: some View {
        let s = settings.strings
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    SettingsHeading(title: s.blockTitle(number), subtitle: s.blocksPositionHint)
                    Menu {
                        Button(role: .destructive, action: deleteBlock) {
                            Label(s.deleteBlock, systemImage: "trash")
                        }
                        .disabled(settings.blocks.count <= 1)
                    } label: {
                        Label(s.blockActions, systemImage: "ellipsis.circle")
                            .labelStyle(.iconOnly)
                    }
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .help(s.blockActions)
                }

                HStack(spacing: 12) {
                    Text(s.preview)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                    BlockPreview(block: block, strings: s,
                                 darkMenuBar: navigation.blockPage == .style ? editingDarkPalette : nil)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .frame(minHeight: 38)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))

                Picker(s.blockSection, selection: Binding(
                    get: { navigation.blockPage },
                    set: { page in
                        guard page != navigation.blockPage else { return }
                        navigation.finishEditing()
                        navigation.blockPage = page
                    })) {
                    ForEach(BlockSettingsPage.allCases) { page in
                        Text(page.title(s)).tag(page)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 14)

            Divider()

            switch navigation.blockPage {
            case .content: BlockContentSettingsView(block: block, navigation: navigation)
            case .style:
                BlockStyleSettingsView(block: block, editingDarkPalette: Binding(
                    get: { editingDarkPalette ?? block.menuBarIsDark },
                    set: { editingDarkPalette = $0 }))
            case .rotation: BlockRotationSettingsView(block: block)
            case .history: BlockHistorySettingsView(block: block)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

}

private struct BlockPreview: View {
    let block: BlockSettings
    let strings: L
    let darkMenuBar: Bool?

    var body: some View {
        let isDark = (block.adaptiveColors ? darkMenuBar : nil) ?? block.menuBarIsDark
        let text = block.displayText
        let title = block.attributedDisplayText(text, darkMenuBar: isDark)
        let width = min(ceil(title.size().width) + 2, block.maxWidth)
        let description = text.isEmpty ? strings.noPreview : text
        Group {
            if title.containsAttachments {
                MonochromeTitlePreview(title: title)
                    .frame(maxWidth: width)
            } else {
                Text(AttributedString(title))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .frame(maxWidth: width, alignment: .leading)
        .padding(.horizontal, 9)
        .frame(minWidth: 34, minHeight: 25)
        .background(isDark ? Color.black : Color.white, in: RoundedRectangle(cornerRadius: 5))
        .overlay {
            if text.isEmpty {
                Text("—")
                    .foregroundStyle(isDark ? Color.white.opacity(0.65) : Color.black.opacity(0.65))
            }
        }
        .accessibilityLabel(description)
        .help(description)
    }
}

/// SwiftUI Text does not display AppKit text attachments.
private struct MonochromeTitlePreview: NSViewRepresentable {
    let title: NSAttributedString

    func makeNSView(context: Context) -> NSTextField {
        let label = NSTextField(labelWithString: "")
        label.lineBreakMode = .byTruncatingTail
        label.maximumNumberOfLines = 1
        return label
    }

    func updateNSView(_ label: NSTextField, context: Context) {
        if !label.attributedStringValue.isEqual(to: title) { label.attributedStringValue = title }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSTextField, context: Context) -> CGSize? {
        let ideal = nsView.intrinsicContentSize
        return CGSize(width: min(ideal.width, proposal.width ?? ideal.width), height: ideal.height)
    }
}

private struct BlockContentSettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Bindable var block: BlockSettings
    let navigation: SettingsNavigation

    var body: some View {
        let s = settings.strings
        Form {
            Section {
                Picker(s.displayMode, selection: Binding(
                    get: { block.dateEnabled },
                    set: { dateEnabled in
                        guard dateEnabled != block.dateEnabled else { return }
                        navigation.finishEditing()
                        block.dateEnabled = dateEnabled
                    })) {
                    Text(s.groupText).tag(false)
                    Text(s.groupDateTime).tag(true)
                }
                .pickerStyle(.segmented)

                if block.dateEnabled {
                    dateFields(s)
                } else {
                    LabeledContent(s.content) {
                        NoAutofillTextFieldView(
                            placeholder: s.content,
                            text: Binding(get: { block.text }, set: { block.setTextLive($0) }),
                            font: block.resolvedFont(size: NSFont.systemFontSize),
                            onBeginEditing: { block.beginTextEditing() },
                            onEndEditing: { block.endTextEditing() })
                    }
                    LabeledContent(s.groupPresets) {
                        Menu(s.choosePreset) {
                            ForEach(Preset.all) { preset in
                                let name = preset.name(settings.isChinese)
                                let example = preset.prefix + preset.text(settings.isChinese) + preset.suffix
                                Button(example == name ? name : "\(name) · \(example)") {
                                    navigation.finishEditing()
                                    // 先切换文字，让历史保存旧的前后缀。
                                    let value = preset.text(settings.isChinese)
                                    if !value.isEmpty { block.text = value }
                                    block.prefix = preset.prefix
                                    block.suffix = preset.suffix
                                }
                            }
                        }
                        .fixedSize()
                    }
                }
            }

            Section(s.groupAffixes) {
                LabeledContent(s.prefix) {
                    NoAutofillTextFieldView(placeholder: s.prefix, text: $block.prefix)
                }
                LabeledContent(s.suffix) {
                    NoAutofillTextFieldView(placeholder: s.suffix, text: $block.suffix)
                }
            }

            Section(s.groupInteraction) {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle(s.calendarOnLeftClick, isOn: $block.calendarOnLeftClick)
                    Text(s.calendarClickHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private func dateFields(_ s: L) -> some View {
        LabeledContent(s.dateFormat) {
            NoAutofillTextFieldView(placeholder: s.dateFormatPlaceholder, text: $block.datePattern,
                                    font: .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular))
        }
        Picker(s.dateLanguage, selection: $block.dateLanguage) {
            ForEach(DateLanguage.allCases) { language in
                Text(language.label(settings.isChinese)).tag(language)
            }
        }
        .pickerStyle(.menu)

        LabeledContent(s.commonDateFormats) {
            Menu(s.choosePreset) {
                ForEach(Self.datePatterns, id: \.self) { pattern in
                    Button(pattern) {
                        navigation.finishEditing()
                        block.datePattern = pattern
                    }
                }
                Divider()
                Button(s.dateScreenshotPreset) {
                    navigation.finishEditing()
                    block.datePattern = BlockSnapshot.defaultDatePattern
                    block.prefix = ""
                    block.suffix = " "
                }
            }
            .fixedSize()
        }

        Text(s.dateFormatHint)
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    private static let datePatterns = [
        BlockSnapshot.defaultDatePattern, "HH:mm", "HH:mm:ss", "yyyy-MM-dd", "yyyy-MM-dd EEE", "M月d日 EEE",
    ]
}
