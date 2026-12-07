import AppKit
import SwiftUI

@MainActor
final class SettingsNavigation: ObservableObject {
    enum Destination: Equatable { case block, general, backup }

    @Published var destination: Destination = .block
    @Published var blockPage: BlockSettingsPage = .content

    func finishEditing(in window: NSWindow? = NSApp.keyWindow) {
        if let editor = window?.firstResponder as? NSTextView, editor.isFieldEditor {
            window?.makeFirstResponder(nil)
        }
        AppSettings.shared.endTextEditing()
    }
}

enum BlockSettingsPage: CaseIterable, Identifiable {
    case content, style, rotation, history

    var id: Self { self }

    func title(_ strings: L) -> String {
        switch self {
        case .content: return strings.content
        case .style: return strings.tabStyle
        case .rotation: return strings.tabRotation
        case .history: return strings.tabHistory
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @ObservedObject var navigation: SettingsNavigation
    @State private var blockToDelete: BlockSettings?

    var body: some View {
        let s = settings.strings
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                ScrollViewReader { scroll in
                    List(selection: sidebarSelection) {
                        Section(s.tabBlocks) {
                            ForEach(Array(settings.blocks.enumerated()), id: \.element.id) { index, block in
                                SidebarBlockRow(block: block, number: index + 1, strings: s)
                                    .tag(block.id)
                            }
                        }
                    }
                    .listStyle(.sidebar)
                    .onChange(of: sidebarSelection.wrappedValue, initial: true) { _, selection in
                        if let selection { scroll.scrollTo(selection) }
                    }
                }

                Button {
                    navigation.finishEditing()
                    settings.addBlock()
                    navigation.blockPage = .content
                    navigation.destination = .block
                } label: {
                    Label(s.addBlock, systemImage: "plus")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderless)
                .padding(.horizontal, 18)
                .padding(.vertical, 7)

                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    Text(s.appSettings)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, 8)
                    sidebarButton(.general, title: s.tabGeneral, icon: "gearshape")
                    sidebarButton(.backup, title: s.groupBackup, icon: "externaldrive")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 10)
            }
            .frame(width: 205)
            .background(.bar)

            Divider()

            switch navigation.destination {
            case .block:
                if let block = settings.selectedBlock,
                   let index = settings.blocks.firstIndex(where: { $0.id == block.id }) {
                    BlockSettingsEditor(block: block, number: index + 1, navigation: navigation) {
                        navigation.finishEditing()
                        blockToDelete = block
                    }
                    // 导入可能以相同 ID 替换对象，也需要清理旧块的视图状态（如搜索）。
                    .id(ObjectIdentifier(block))
                }
            case .general:
                GeneralSettingsView()
            case .backup:
                BackupSettingsView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .alert(s.deleteBlockConfirmTitle, isPresented: Binding(
            get: { blockToDelete != nil },
            set: { if !$0 { blockToDelete = nil } }), presenting: blockToDelete) { block in
            Button(s.deleteBlock, role: .destructive) { settings.removeBlock(block) }
            Button(s.cancel, role: .cancel) {}
        } message: { block in
            Text(s.deleteBlockConfirmMessage(block.label(settings.isChinese)))
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if navigation.destination == .general { settings.refreshLoginItemState() }
        }
    }

    private var sidebarSelection: Binding<UUID?> {
        Binding {
            navigation.destination == .block ? settings.selectedBlock?.id : nil
        } set: { id in
            guard let id, navigation.destination != .block || id != settings.selectedBlockID else { return }
            navigation.finishEditing()
            settings.selectedBlockID = id
            navigation.destination = .block
        }
    }

    private func sidebarButton(_ destination: SettingsNavigation.Destination, title: String, icon: String) -> some View {
        let selected = navigation.destination == destination
        return Button {
            guard !selected else { return }
            navigation.finishEditing()
            navigation.destination = destination
        } label: {
            Label {
                Text(title).fontWeight(selected ? .semibold : .regular)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(selected ? Color.primary : Color.accentColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
            .background(selected ? Color.accentColor.opacity(0.19) : .clear,
                        in: RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct SidebarBlockRow: View {
    @ObservedObject var block: BlockSettings
    let number: Int
    let strings: L

    var body: some View {
        let title = block.label(strings.isChinese)
        Label {
            HStack(spacing: 6) {
                Text("\(number)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Text(title)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        } icon: {
            Image(systemName: block.dateEnabled ? "calendar" : "menubar.rectangle")
        }
        .accessibilityLabel("\(strings.blockTitle(number)), \(title)")
        .help(title)
    }
}

struct SettingsHeading: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
