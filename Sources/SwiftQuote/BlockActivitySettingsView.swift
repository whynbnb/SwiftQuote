import AppKit
import SwiftUI

struct BlockRotationSettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @ObservedObject var block: BlockSettings
    @FocusState private var focusedItem: UUID?

    var body: some View {
        let s = settings.strings
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 9) {
                    HStack {
                        Text(s.rotationEnabled)
                        Spacer()
                        Toggle(s.rotationEnabled, isOn: $block.rotationEnabled)
                            .labelsHidden()
                            .toggleStyle(.switch)
                    }
                    Divider()
                    HStack {
                        Text(s.rotationInterval)
                        Spacer()
                        Picker(s.rotationInterval, selection: $block.rotationInterval) {
                            ForEach(RotationInterval.allCases) { interval in
                                Text(interval.label(settings.isChinese)).tag(interval)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .fixedSize()
                    }
                    HStack {
                        Text(s.rotationOrder)
                        Spacer()
                        Picker(s.rotationOrder, selection: $block.rotationOrder) {
                            Text(s.rotationSequential).tag(RotationOrder.sequential)
                            Text(s.rotationRandom).tag(RotationOrder.random)
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .fixedSize()
                    }
                }
                .padding(12)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
                .disabled(block.dateEnabled)

                if block.dateEnabled {
                    Text(s.rotationDisabledByDate)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if block.activeRotationItems.count < 2 {
                    Text(s.rotationNeedsTwo)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(s.rotationItemsTitle)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button(s.menuNextItem) { RotationController.shared.nextManually(block: block) }
                        .disabled(!block.rotationEnabled || block.activeRotationItems.count < 2)
                    Button(block.rotationPaused ? s.menuResumeRotation : s.menuPauseRotation) {
                        RotationController.shared.togglePause(block: block)
                    }
                    .disabled(!block.rotationEnabled)
                }

                HStack {
                    Button {
                        let item = RotationItem(text: "")
                        block.rotationItems.append(item)
                        focusedItem = item.id
                    } label: {
                        Label(s.rotationAddItem, systemImage: "plus")
                    }
                    Button(s.rotationAddCurrent) { block.addCurrentTextToRotation() }
                        .disabled(block.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                  || block.rotationItems.contains { $0.text == block.text })
                    Spacer()
                    if block.rotationItems.count > 1 {
                        Text(s.dragToReorder).font(.caption).foregroundStyle(.secondary)
                    }
                }

                if block.rotationItems.isEmpty {
                    ContentUnavailableView(s.rotationEmpty, systemImage: "arrow.triangle.2.circlepath")
                        .frame(maxHeight: .infinity)
                } else {
                    List {
                        ForEach($block.rotationItems) { $item in
                            HStack(spacing: 8) {
                                TextField(s.rotationItemPlaceholder, text: $item.text)
                                    .textFieldStyle(.roundedBorder)
                                    .focused($focusedItem, equals: item.id)
                                if item.text == block.text && !item.text.isEmpty {
                                    Text(s.current).font(.caption).foregroundStyle(.secondary)
                                }
                                Button {
                                    block.rotationItems.removeAll { $0.id == item.id }
                                } label: {
                                    Label(s.deleteRotationItem, systemImage: "minus.circle")
                                        .labelStyle(.iconOnly)
                                }
                                .buttonStyle(.borderless)
                                .help(s.deleteRotationItem)
                            }
                        }
                        .onMove { block.rotationItems.move(fromOffsets: $0, toOffset: $1) }
                        .onDelete { block.rotationItems.remove(atOffsets: $0) }
                    }
                    .listStyle(.bordered(alternatesRowBackgrounds: true))
                }
            }
            .disabled(block.dateEnabled)
            .controlSize(.small)
            .padding(.horizontal, 22)
            .padding(.bottom, 16)
        }
    }
}

struct BlockHistorySettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @ObservedObject var block: BlockSettings
    @State private var query = ""
    @State private var confirmsClear = false

    var body: some View {
        let s = settings.strings
        let items = filteredHistory
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Toggle(s.trackHistory, isOn: $block.trackHistory)
                Spacer()
                Stepper(value: $block.historyLimit, in: 1...100) {
                    Text("\(s.historyLimit): \(block.historyLimit)")
                        .monospacedDigit()
                }
                .fixedSize()
            }

            Text(s.historyHint)
                .font(.caption)
                .foregroundStyle(.secondary)

            if block.dateEnabled {
                Label(s.dateHistoryHint, systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !block.text.isEmpty {
                LabeledContent(block.dateEnabled ? s.savedText : s.current) {
                    Text(block.prefix + block.text + block.suffix)
                        .lineLimit(1)
                        .help(block.prefix + block.text + block.suffix)
                }
                .font(.callout)
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                NoAutofillTextFieldView(placeholder: s.searchHistory, text: $query)
                if !query.isEmpty {
                    Button {
                        NSApp.keyWindow?.makeFirstResponder(nil)
                        query = ""
                    } label: {
                        Label(s.clearSearch, systemImage: "xmark.circle.fill")
                            .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.borderless)
                    .help(s.clearSearch)
                }
                Button(role: .destructive) {
                    confirmsClear = true
                } label: {
                    Label(s.clearAll, systemImage: "trash")
                }
                .disabled(block.history.isEmpty)
                .fixedSize()
            }

            if items.isEmpty {
                ContentUnavailableView(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? s.noHistory : s.noSearchResults, systemImage: "clock")
                    .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(items) { entry in
                        historyRow(entry, strings: s)
                    }
                    .onDelete { offsets in
                        for index in offsets { block.removeHistory(items[index]) }
                    }
                }
                .listStyle(.bordered(alternatesRowBackgrounds: true))
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .alert(s.clearHistoryConfirmTitle, isPresented: $confirmsClear) {
            Button(s.clearAll, role: .destructive) { block.history = [] }
            Button(s.cancel, role: .cancel) {}
        } message: {
            Text(s.clearHistoryConfirmMessage)
        }
    }

    private func historyRow(_ entry: HistoryEntry, strings: L) -> some View {
        HStack(spacing: 8) {
            Button {
                block.togglePinned(entry)
            } label: {
                Label(entry.isPinned ? strings.unpin : strings.pin,
                      systemImage: entry.isPinned ? "pin.fill" : "pin")
                    .labelStyle(.iconOnly)
                    .foregroundStyle(entry.isPinned ? Color.orange : Color.secondary)
            }
            .buttonStyle(.borderless)
            .help(entry.isPinned ? strings.unpin : strings.pin)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.text).lineLimit(1)
                if entry.displayValue != entry.text {
                    Text(entry.displayValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .help(entry.displayValue)

            Spacer()

            Button(strings.apply) { block.applyHistory(entry) }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(block.dateEnabled)

            Button {
                block.removeHistory(entry)
            } label: {
                Label(strings.deleteHistoryItem, systemImage: "trash")
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
            .help(strings.deleteHistoryItem)
        }
    }

    private var filteredHistory: [HistoryEntry] {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let items = block.displayHistory
        guard !value.isEmpty else { return items }
        return items.filter {
            $0.text.localizedCaseInsensitiveContains(value)
                || $0.prefix.localizedCaseInsensitiveContains(value)
                || $0.suffix.localizedCaseInsensitiveContains(value)
        }
    }
}
