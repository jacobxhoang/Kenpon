//
//  ReaderSettingsSheet.swift
//  Tachidoku
//
//  The reader's quick settings: the sheet behind the gear on the bottom bar.
//  Reading mode, rotation, tap zones, background colour, side padding, crop
//  borders and autoscroll, changing the chapter being read straight away.
//

import SwiftUI

struct ReaderSettingsSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.appTheme) private var theme

    let mode: Binding<ReadingMode>
    let tapZone: Binding<ReaderTapZone>
    let cropBorders: Binding<Bool>
    let autoScroll: Binding<Bool>

    private var backgroundOptions: [ReaderBackground] {
        [.black, .dim, .white, .system, .auto]
    }

    private var rotation: Binding<ReaderOrientationOption> {
        Binding(
            get: { store.settings.aidoku.readerOrientation },
            set: { store.settings.aidoku.readerOrientation = $0 }
        )
    }

    private var background: Binding<ReaderBackground> {
        Binding(
            get: { store.settings.readerBackground },
            set: { store.settings.readerBackground = $0 }
        )
    }

    private var sidePadding: Binding<Double> {
        Binding(
            get: { store.settings.aidoku.webtoonSidePadding },
            set: { store.settings.aidoku.webtoonSidePadding = min(max($0.rounded(), 0), 50) }
        )
    }

    private var readingModeSubtitle: String {
        mode.wrappedValue == .automatic ? "Default" : mode.wrappedValue.title
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                menuRow(
                    icon: "book",
                    title: "Reading Mode",
                    subtitle: readingModeSubtitle,
                    selection: mode,
                    options: ReadingMode.allCases,
                    optionTitle: { $0.title }
                )
                menuRow(
                    icon: "rotate.right",
                    title: "Rotation",
                    subtitle: rotation.wrappedValue.title,
                    selection: rotation,
                    options: ReaderOrientationOption.allCases,
                    optionTitle: { $0.title }
                )
                menuRow(
                    icon: "hand.tap",
                    title: "Tap zones",
                    subtitle: tapZone.wrappedValue.title,
                    selection: tapZone,
                    options: ReaderTapZone.allCases,
                    optionTitle: { $0.title }
                )
                menuRow(
                    icon: "moon.fill",
                    title: "Background color",
                    subtitle: background.wrappedValue.title,
                    selection: background,
                    options: backgroundOptions,
                    optionTitle: { $0.title }
                )
                sidePaddingRow
                toggleRow(
                    icon: "crop",
                    title: "Crop borders",
                    isOn: cropBorders
                )
                toggleRow(
                    icon: autoScroll.wrappedValue ? "pause.circle" : "play.circle",
                    title: "Autoscroll",
                    subtitle: autoScroll.wrappedValue ? "Enable" : "Disable",
                    isOn: autoScroll
                )
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
        .background(theme.background.ignoresSafeArea())
        .tint(theme.primary)
        .onChange(of: store.settings) { store.save() }
        .onDisappear { store.save() }
    }

    // MARK: - Rows

    private func menuRow<Value: Hashable>(
        icon: String,
        title: String,
        subtitle: String,
        selection: Binding<Value>,
        options: [Value],
        optionTitle: @escaping (Value) -> String
    ) -> some View {
        Menu {
            Picker(title, selection: selection) {
                ForEach(options, id: \.self) { option in
                    Text(optionTitle(option)).tag(option)
                }
            }
        } label: {
            rowLabel(icon: icon, title: title, subtitle: subtitle)
        }
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel(title)
        .accessibilityValue(subtitle)
        .accessibilityHint("Opens the choices for \(title.lowercased())")
    }

    private func rowLabel(icon: String, title: String, subtitle: String?) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .regular))
                .frame(width: 30)
                .foregroundStyle(theme.onBackground)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.title3)
                    .foregroundStyle(theme.onBackground)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(theme.onSurfaceVariant)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var sidePaddingRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 16) {
                Image(systemName: "arrow.left.and.right")
                    .font(.system(size: 22, weight: .regular))
                    .frame(width: 30)
                    .foregroundStyle(theme.onBackground)
                    .accessibilityHidden(true)
                Text("Side padding")
                    .font(.title3)
                    .foregroundStyle(theme.onBackground)
                Spacer(minLength: 8)
                Button {
                    sidePadding.wrappedValue = 0
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.body.weight(.medium))
                        .foregroundStyle(theme.onBackground)
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Reset side padding")
            }
            HStack(spacing: 14) {
                Slider(value: sidePadding, in: 0...50, step: 1)
                    .accessibilityLabel("Side padding")
                    .accessibilityValue("\(Int(sidePadding.wrappedValue)) percent")
                Text("\(Int(sidePadding.wrappedValue))%")
                    .font(.body.monospacedDigit())
                    .foregroundStyle(theme.onBackground)
                    .frame(width: 44, alignment: .trailing)
            }
            .padding(.leading, 46)
        }
        .padding(.leading, 24)
        .padding(.trailing, 16)
        .padding(.vertical, 2)
    }

    private func toggleRow(
        icon: String,
        title: String,
        subtitle: String? = nil,
        isOn: Binding<Bool>
    ) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .regular))
                .frame(width: 30)
                .foregroundStyle(theme.onBackground)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.title3)
                    .foregroundStyle(theme.onBackground)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(theme.onSurfaceVariant)
                }
            }
            Spacer(minLength: 8)
            Toggle(title, isOn: isOn)
                .labelsHidden()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 6)
        .frame(minHeight: 48)
    }
}
