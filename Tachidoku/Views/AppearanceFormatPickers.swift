//
//  AppearanceFormatPickers.swift
//  Tachidoku
//
//  Native selection pages for the Appearance date and time formats.
//

import SwiftUI

struct AppearanceDateFormatsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            Group {
            Section {
                ForEach(DisplayDateFormat.allCases) { option in
                    row(
                        title: option.menuTitle,
                        selected: store.settings.aidoku.displayDateFormat == option
                    ) {
                        store.settings.aidoku.displayDateFormat = option
                    }
                }
            } footer: {
                Text("How dates appear in chapter lists, history and backups.")
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Date format")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: store.settings) { store.save() }
    }

    private func row(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.tint)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

struct AppearanceTimeFormatsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            Group {
            Section {
                ForEach(DisplayTimeFormat.allCases) { option in
                    row(
                        title: option.menuTitle,
                        selected: store.settings.aidoku.displayTimeFormat == option
                    ) {
                        store.settings.aidoku.displayTimeFormat = option
                    }
                }
            } footer: {
                Text("How times appear in history and backup timestamps.")
            }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Time format")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: store.settings) { store.save() }
    }

    private func row(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.tint)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}
