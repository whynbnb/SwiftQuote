import AppKit
import SwiftUI

struct BlockStyleSettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Bindable var block: BlockSettings
    @Binding var editingDarkPalette: Bool

    var body: some View {
        let s = settings.strings
        Form {
            Section(s.groupTypography) {
                Picker(s.fontFamily, selection: $block.fontFamily) {
                    Text(s.systemDefault).tag(String?.none)
                    ForEach(AppSettings.availableFontFamilies, id: \.self) { family in
                        Text(family).tag(Optional(family))
                    }
                }
                .pickerStyle(.menu)

                Picker(s.fontWeight, selection: $block.fontWeight) {
                    ForEach(FontWeight.allCases) { weight in
                        Text(weight.label(settings.isChinese)).tag(weight)
                    }
                }
                .pickerStyle(.menu)

                slider(s.fontSize, value: $block.fontSize, in: 9...21, step: 0.5,
                       display: "\(block.fontSize.formatted(.number.precision(.fractionLength(1)))) pt")
                slider(s.tracking, value: $block.tracking, in: -2...5, step: 0.1,
                       display: block.tracking.formatted(.number.precision(.fractionLength(1))))
                slider(s.maxWidth, value: $block.maxWidth, in: 40...400, step: 5,
                       display: "\(Int(block.maxWidth)) pt")
            }

            Section {
                Toggle(s.monochromeEmoji, isOn: $block.monochromeEmoji)
                    .help(s.monochromeEmojiHint)
                Text(s.monochromeEmojiHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle(s.adaptiveColors, isOn: $block.adaptiveColors)
                if block.adaptiveColors {
                    Picker(s.editPalette, selection: $editingDarkPalette) {
                        Text(s.lightBarColors).tag(false)
                        Text(s.darkBarColors).tag(true)
                    }
                    .pickerStyle(.segmented)
                    if editingDarkPalette {
                        palette(entries: $block.darkBarColorEntries, darkBackground: true)
                    } else {
                        palette(entries: $block.lightBarColorEntries, darkBackground: false)
                    }
                } else {
                    palette(entries: $block.colorEntries, darkBackground: block.menuBarIsDark)
                }

                Button(s.resetColors) { block.resetColorsToDefault() }
            } header: {
                Text(s.tabColors)
            } footer: {
                Text(s.colorsHint)
            }
        }
        .formStyle(.grouped)
    }

    private func slider(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>,
                        step: Double, display: String) -> some View {
        HStack(spacing: 10) {
            Slider(value: value, in: range, step: step) { Text(title) }
            Text(display)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 57, alignment: .trailing)
                .accessibilityHidden(true)
        }
    }

    private func palette(entries: Binding<[ColorEntry]>, darkBackground: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ColorListEditor(entries: entries, strings: settings.strings)
            contrastNotice(entries: entries.wrappedValue, backgroundIsDark: darkBackground)
        }
    }

    /// 大字号使用 WCAG 3:1 阈值，其余使用 4.5:1。
    private var contrastThreshold: Double {
        if block.fontSize >= 18 || (block.fontSize >= 14 && block.fontWeight.isBoldLike) {
            return 3
        }
        return 4.5
    }

    @ViewBuilder
    private func contrastNotice(entries: [ColorEntry], backgroundIsDark: Bool) -> some View {
        let s = settings.strings
        let threshold = contrastThreshold
        if let report = ContrastChecker.report(entries: entries,
                                                darkBackground: backgroundIsDark,
                                                threshold: threshold) {
            if report.failingCount > 0 {
                Label(s.contrastWarning(report.minRatio, threshold, report.failingCount,
                                        backgroundIsDark ? s.whiteColor : s.blackColor),
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(s.contrastOK(report.minRatio, threshold))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct ColorListEditor: View {
    @Binding var entries: [ColorEntry]
    let strings: L
    @State private var newColor = Color.white

    var body: some View {
        HStack(spacing: 10) {
            ColorPicker(strings.addColor, selection: $newColor, supportsOpacity: false)
                .labelsHidden()
            Button(strings.addColor) {
                entries.append(ColorEntry(hex: NSColor(newColor).hexString))
            }
        }

        List {
            ForEach(entries) { entry in
                HStack {
                    ColorPicker(entry.hex, selection: colorBinding(entry.id), supportsOpacity: false)
                        .font(.system(.callout, design: .monospaced))
                    Spacer()
                    Button {
                        entries.removeAll { $0.id == entry.id }
                    } label: {
                        Label(strings.deleteColor, systemImage: "minus.circle")
                            .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.borderless)
                    .help(strings.deleteColor)
                    .disabled(entries.count <= 1)
                }
                .padding(.vertical, 2)
            }
            .onMove { offsets, destination in
                entries.move(fromOffsets: offsets, toOffset: destination)
            }
        }
        .listStyle(.bordered(alternatesRowBackgrounds: true))
        .frame(height: CGFloat(min(max(entries.count, 2), 5)) * 31 + 6)
    }

    private func colorBinding(_ id: UUID) -> Binding<Color> {
        Binding(
            get: {
                guard let i = entries.firstIndex(where: { $0.id == id }) else { return .white }
                return Color(nsColor: NSColor(hex: entries[i].hex) ?? .white)
            },
            set: { newValue in
                guard let i = entries.firstIndex(where: { $0.id == id }) else { return }
                entries[i].hex = NSColor(newValue).hexString
            }
        )
    }
}

/// WCAG 对比度估算：菜单栏背景按纯黑/纯白近似。
private enum ContrastChecker {
    struct Report {
        let minRatio: Double
        let failingCount: Int
    }

    static func report(entries: [ColorEntry], darkBackground: Bool,
                       threshold: Double) -> Report? {
        let backgroundLuminance = darkBackground ? 0.0 : 1.0
        var minRatio = Double.greatestFiniteMagnitude
        var failing = 0
        var valid = 0

        for entry in entries {
            guard let color = NSColor(hex: entry.hex)?.usingColorSpace(.sRGB) else { continue }
            valid += 1
            let ratio = contrastRatio(relativeLuminance(color), backgroundLuminance)
            minRatio = min(minRatio, ratio)
            if ratio < threshold { failing += 1 }
        }

        guard valid > 0 else { return nil }
        return Report(minRatio: minRatio, failingCount: failing)
    }

    private static func relativeLuminance(_ color: NSColor) -> Double {
        func channel(_ value: CGFloat) -> Double {
            let v = Double(value)
            return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(color.redComponent)
            + 0.7152 * channel(color.greenComponent)
            + 0.0722 * channel(color.blueComponent)
    }

    private static func contrastRatio(_ lhs: Double, _ rhs: Double) -> Double {
        let lighter = max(lhs, rhs)
        let darker = min(lhs, rhs)
        return (lighter + 0.05) / (darker + 0.05)
    }
}
