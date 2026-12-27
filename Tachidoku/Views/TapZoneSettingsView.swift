//
//  TapZoneSettingsView.swift
//  Tachidoku
//
//  Mihon's Tap zones screen: a layout for paged reading and one for webtoon
//  reading, each shown as a diagram, with the reader's tap options beneath it.
//

import SwiftUI

enum TapZoneMode: String, CaseIterable, Identifiable {
    case paged
    case webtoon

    var id: String { rawValue }
    var title: String { self == .paged ? "Paged" : "Webtoon" }
}

struct TapZoneSettingsView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.appTheme) private var theme

    @State private var mode: TapZoneMode

    init(initialMode: TapZoneMode = .paged) {
        _mode = State(initialValue: initialMode)
    }

    private var selectedZone: ReaderTapZone {
        mode == .paged ? store.settings.aidoku.pagedTapZone : store.settings.aidoku.webtoonTapZone
    }

    private var visibleInvert: Binding<TapZoneInvertOption> {
        Binding(
            get: {
                mode == .paged
                    ? store.settings.aidoku.pagedTapZoneInvert
                    : store.settings.aidoku.webtoonTapZoneInvert
            },
            set: { value in
                if mode == .paged {
                    store.settings.aidoku.pagedTapZoneInvert = value
                } else {
                    store.settings.aidoku.webtoonTapZoneInvert = value
                }
            }
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.section) {
                Picker("Tap zone mode", selection: $mode) {
                    ForEach(TapZoneMode.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal, Space.edge)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(ReaderTapZone.allCases) { zone in
                            zoneCard(zone)
                        }
                    }
                    .padding(.horizontal, Space.edge)
                    .padding(.vertical, 4)
                }

                VStack(spacing: 0) {
                    toggleRow(
                        "Animate page transitions",
                        systemImage: "square.stack.3d.down.right",
                        isOn: Binding(
                            get: { store.settings.aidoku.animatePageTransitions },
                            set: { store.settings.aidoku.animatePageTransitions = $0 }
                        )
                    )

                    Rectangle()
                        .fill(theme.onBackground.opacity(0.10))
                        .frame(height: 1)
                        .padding(.horizontal, 16)

                    pickerRow(
                        "Invert tap zones",
                        systemImage: "arrow.left.arrow.right",
                        selection: visibleInvert
                    )

                    Rectangle()
                        .fill(theme.onBackground.opacity(0.10))
                        .frame(height: 1)
                        .padding(.horizontal, 16)

                    toggleRow(
                        "Show tap zones when starting reading.",
                        systemImage: "hand.tap",
                        isOn: Binding(
                            get: { store.settings.aidoku.showsTapZonesOnStart },
                            set: { store.settings.aidoku.showsTapZonesOnStart = $0 }
                        )
                    )
                }
                .background(theme.surfaceContainer, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, Space.edge)
            }
            .padding(.vertical, 12)
        }
        .themedScreenBackground()
        .navigationTitle("Tap zones")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: store.settings) { store.save() }
    }

    private func zoneCard(_ zone: ReaderTapZone) -> some View {
        let selected = selectedZone == zone
        return Button {
            if mode == .paged {
                store.settings.aidoku.pagedTapZone = zone
            } else {
                store.settings.aidoku.webtoonTapZone = zone
            }
        } label: {
            VStack(spacing: 12) {
                TapZoneDiagram(
                    zone: zone,
                    framed: true,
                    borderColor: selected ? theme.onPrimary : theme.onSurfaceVariant.opacity(0.55)
                )
                .frame(width: 104, height: 164)

                HStack(spacing: 7) {
                    ZStack {
                        Circle()
                            .strokeBorder(
                                selected ? theme.onPrimary.opacity(0.75) : theme.onSurfaceVariant.opacity(0.55),
                                lineWidth: 2
                            )
                        if selected {
                            Circle().fill(theme.onPrimary)
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(theme.primary)
                        }
                    }
                    .frame(width: 22, height: 22)

                    Text(zone.title)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(selected ? theme.onPrimary : theme.onBackground)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .frame(width: 152)
            .background(
                selected ? theme.primary : Color.clear,
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(zone.title)
        .accessibilityValue(selected ? "Selected" : "Not selected")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func pickerRow(
        _ title: String,
        systemImage: String,
        selection: Binding<TapZoneInvertOption>
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(theme.onSurfaceVariant)
                .frame(width: 28)
                .accessibilityHidden(true)

            Text(title)
                .font(.body)
                .foregroundStyle(theme.onBackground)

            Spacer(minLength: 8)

            Picker(title, selection: selection) {
                ForEach(TapZoneInvertOption.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .tint(theme.primary)
            .accessibilityLabel(title)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .frame(minHeight: 56)
    }

    private func toggleRow(_ title: String, systemImage: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(theme.onSurfaceVariant)
                .frame(width: 28)
                .accessibilityHidden(true)

            Toggle(isOn: isOn) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(theme.onBackground)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 56)
    }
}

/// A tap zone layout drawn as the coloured regions it creates: blue goes to the
/// previous page, green to the next and black opens the reader's controls.
struct TapZoneDiagram: View {
    let zone: ReaderTapZone
    var framed = false
    var opacity: Double = 1
    var borderColor: Color = .white

    private let previousColor = Color(red: 0.19, green: 0.35, blue: 0.62)
    private let nextColor = Color(red: 0.17, green: 0.45, blue: 0.29)

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let inset: CGFloat = framed ? 4 : 0
            ZStack {
                if framed {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(Color.black.opacity(0.25))
                }

                ForEach(Array(regions.enumerated()), id: \.offset) { _, region in
                    let frame = mapped(region.rect, size: size, inset: inset)
                    Rectangle()
                        .fill(region.color)
                        .frame(width: frame.width, height: frame.height)
                        .position(x: frame.midX, y: frame.midY)
                }

                ForEach(Array(symbols.enumerated()), id: \.offset) { _, symbol in
                    let point = mapped(symbol.point, size: size, inset: inset)
                    Image(systemName: symbol.symbol)
                        .font(.system(size: max(min(size.width, size.height) * 0.15, 10), weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .position(point)
                }

                if zone == .disabled {
                    Path { path in
                        let start = mapped(CGPoint(x: 0.28, y: 0.16), size: size, inset: inset)
                        let end = mapped(CGPoint(x: 0.72, y: 0.84), size: size, inset: inset)
                        path.move(to: start)
                        path.addLine(to: end)
                    }
                    .stroke(borderColor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: framed ? 15 : 0, style: .continuous))
            .overlay {
                if framed {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(borderColor, lineWidth: 2.5)
                }
            }
        }
        .opacity(opacity)
    }

    private struct Region {
        let rect: CGRect
        let color: Color
    }

    private struct Symbol {
        let point: CGPoint
        let symbol: String
    }

    private var regions: [Region] {
        let blue = previousColor
        let green = nextColor
        let black = Color.black
        switch zone {
        case .disabled:
            return []
        case .lShaped:
            return [
                Region(rect: CGRect(x: 0, y: 0, width: 1, height: 0.34), color: blue),
                Region(rect: CGRect(x: 0, y: 0.34, width: 0.34, height: 0.32), color: blue),
                Region(rect: CGRect(x: 0.66, y: 0.34, width: 0.34, height: 0.32), color: green),
                Region(rect: CGRect(x: 0, y: 0.66, width: 1, height: 0.34), color: green),
                Region(rect: CGRect(x: 0.34, y: 0.34, width: 0.32, height: 0.32), color: black),
            ]
        case .rightAndLeft:
            return [
                Region(rect: CGRect(x: 0, y: 0, width: 0.34, height: 1), color: blue),
                Region(rect: CGRect(x: 0.66, y: 0, width: 0.34, height: 1), color: green),
                Region(rect: CGRect(x: 0.34, y: 0, width: 0.32, height: 1), color: black),
            ]
        case .edge:
            return [
                Region(rect: CGRect(x: 0, y: 0, width: 0.25, height: 1), color: green),
                Region(rect: CGRect(x: 0.75, y: 0, width: 0.25, height: 1), color: green),
                Region(rect: CGRect(x: 0.25, y: 0.5, width: 0.5, height: 0.5), color: blue),
                Region(rect: CGRect(x: 0.25, y: 0, width: 0.5, height: 0.5), color: black),
            ]
        case .kindle:
            return [
                Region(rect: CGRect(x: 0, y: 0, width: 1, height: 0.34), color: black),
                Region(rect: CGRect(x: 0, y: 0.34, width: 0.5, height: 0.66), color: blue),
                Region(rect: CGRect(x: 0.5, y: 0.34, width: 0.5, height: 0.66), color: green),
            ]
        }
    }

    private var symbols: [Symbol] {
        switch zone {
        case .disabled:
            return []
        case .lShaped:
            return [
                Symbol(point: CGPoint(x: 0.5, y: 0.17), symbol: "chevron.left"),
                Symbol(point: CGPoint(x: 0.5, y: 0.83), symbol: "chevron.right"),
                Symbol(point: CGPoint(x: 0.5, y: 0.5), symbol: "ellipsis"),
            ]
        case .rightAndLeft:
            return [
                Symbol(point: CGPoint(x: 0.17, y: 0.5), symbol: "chevron.left"),
                Symbol(point: CGPoint(x: 0.83, y: 0.5), symbol: "chevron.right"),
                Symbol(point: CGPoint(x: 0.5, y: 0.5), symbol: "ellipsis"),
            ]
        case .edge:
            return [
                Symbol(point: CGPoint(x: 0.125, y: 0.5), symbol: "chevron.right"),
                Symbol(point: CGPoint(x: 0.875, y: 0.5), symbol: "chevron.right"),
                Symbol(point: CGPoint(x: 0.5, y: 0.75), symbol: "chevron.left"),
                Symbol(point: CGPoint(x: 0.5, y: 0.25), symbol: "ellipsis"),
            ]
        case .kindle:
            return [
                Symbol(point: CGPoint(x: 0.5, y: 0.17), symbol: "ellipsis"),
                Symbol(point: CGPoint(x: 0.25, y: 0.67), symbol: "chevron.left"),
                Symbol(point: CGPoint(x: 0.75, y: 0.67), symbol: "chevron.right"),
            ]
        }
    }

    private func mapped(_ rect: CGRect, size: CGSize, inset: CGFloat) -> CGRect {
        let width = max(size.width - inset * 2, 1)
        let height = max(size.height - inset * 2, 1)
        return CGRect(
            x: inset + rect.minX * width,
            y: inset + rect.minY * height,
            width: rect.width * width,
            height: rect.height * height
        )
    }

    private func mapped(_ point: CGPoint, size: CGSize, inset: CGFloat) -> CGPoint {
        CGPoint(
            x: inset + point.x * max(size.width - inset * 2, 1),
            y: inset + point.y * max(size.height - inset * 2, 1)
        )
    }
}

extension ReaderTapZone {
    enum TapAction {
        case previous
        case next
        case menu
    }

    /// What a tap at a point in a view of this size does.
    func action(at point: CGPoint, in size: CGSize, inverted: Bool) -> TapAction {
        action(at: point, in: size, inversion: inverted ? .both : .none)
    }

    /// What a tap does with the chosen inversion: the point is mirrored on the axes the
    /// setting inverts before the zone is looked up.
    func action(at point: CGPoint, in size: CGSize, inversion: TapZoneInvertOption) -> TapAction {
        guard size.width > 0, size.height > 0 else { return .menu }
        var x = min(max(point.x / size.width, 0), 1)
        var y = min(max(point.y / size.height, 0), 1)
        if inversion.invertsHorizontal { x = 1 - x }
        if inversion.invertsVertical { y = 1 - y }
        return baseAction(x: x, y: y)
    }

    private func baseAction(x: CGFloat, y: CGFloat) -> TapAction {
        switch self {
        case .disabled:
            return .menu
        case .rightAndLeft:
            if x < 0.34 {
                return .previous
            } else if x > 0.66 {
                return .next
            } else {
                return .menu
            }
        case .lShaped:
            if y < 0.34 {
                return .previous
            } else if y > 0.66 {
                return .next
            } else if x < 0.34 {
                return .previous
            } else if x > 0.66 {
                return .next
            } else {
                return .menu
            }
        case .edge:
            if x < 0.25 || x > 0.75 {
                return .next
            } else if y > 0.5 {
                return .previous
            } else {
                return .menu
            }
        case .kindle:
            if y < 0.34 {
                return .menu
            } else if x < 0.5 {
                return .previous
            } else {
                return .next
            }
        }
    }
}
