//
//  Components.swift
//  Yomu
//

import SwiftUI
import UIKit

struct MangaCover: View {
    let manga: Manga
    var source: MangaSource?
    var cornerRadius: CGFloat = 12

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var image: UIImage?

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color.secondary.opacity(0.12))
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.08), lineWidth: 0.5)
            }
            .accessibilityHidden(true)
            .task(id: coverKey) {
                let loaded = await ImageStore.shared.coverImage(for: manga, source: source)
                if reduceMotion {
                    image = loaded
                } else {
                    withAnimation(.easeOut(duration: 0.22)) { image = loaded }
                }
            }
    }

    /// Loads again when the source hands over a better cover: the details call usually has one
    /// where the listing had none.
    private var coverKey: String {
        "\(manga.id)|\(manga.thumbnailURL?.absoluteString ?? "-")"
    }
}

/// A cover in a source's listing, laid out the way Aidoku shows them: the title sits on the
/// cover over a dark gradient at the bottom, with tight corners and a hairline border.
struct SourceCoverCell: View {
    let manga: Manga
    var source: MangaSource?
    var transitionNamespace: Namespace.ID? = nil

    private static let gradient = Gradient(
        colors: (0...24).map { offset -> Color in
            let ratio = CGFloat(offset) / 24
            return Color.black.opacity(0.7 * pow(ratio, CGFloat(3)))
        }
    )

    var body: some View {
        MangaCover(manga: manga, source: source, cornerRadius: 5)
            .modifier(CoverZoomSource(id: manga.id, namespace: transitionNamespace))
            .overlay {
                LinearGradient(gradient: Self.gradient, startPoint: .top, endPoint: .bottom)
            }
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Color(uiColor: .quaternarySystemFill), lineWidth: 1)
            }
            .overlay(alignment: .bottomLeading) {
                Text(manga.title)
                    .foregroundStyle(.white)
                    .font(.system(size: 15, weight: .medium))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .padding(8)
            }
    }
}

/// The control row above a source's catalogue: the native segmented switch between a source's
/// popular and latest lists.
struct SourceListingBar: View {
    @Binding var mode: BrowseMode
    var showsListings = true

    var body: some View {
        if showsListings {
            Picker("List", selection: $mode) {
                ForEach(BrowseMode.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, Space.edge)
            .padding(.top, Space.snug)
            .padding(.bottom, 12)
        }
    }
}

/// A repository's extension icon: the picture the repository publishes when it has one, and the
/// package box when it doesn't (or while it loads).
struct ExtensionIcon: View {
    let url: URL?
    var size: CGFloat = 38

    @State private var image: UIImage?
    @State private var loadedURL: URL?

    private var corner: CGFloat { size >= 34 ? 9 : 8 }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "shippingbox")
                    .font(size >= 34 ? .title3 : .footnote)
                    .foregroundStyle(.tint)
            }
        }
        .frame(width: size, height: size)
        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: corner, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .task(id: url) {
            if loadedURL == url, image != nil { return }
            loadedURL = url
            guard let url else {
                withAnimation(.easeOut(duration: 0.18)) { image = nil }
                return
            }
            let loaded = await ImageStore.shared.extensionIcon(for: url)
            guard !Task.isCancelled, loadedURL == url else { return }
            withAnimation(.easeOut(duration: 0.22)) { image = loaded }
        }
        .accessibilityHidden(true)
    }
}

/// A chapter's download state as the small mark a list puts beside it: waiting its turn,
/// downloading now, kept on the device, or failed.
struct DownloadBadge: View {
    let state: DownloadStore.State

    var body: some View {
        switch state {
        case .queued:
            Image(systemName: "clock")
                .foregroundStyle(.secondary)
                .accessibilityLabel("Queued to download")
        case .downloading:
            ProgressView()
                .controlSize(.mini)
                .accessibilityLabel("Downloading")
        case .downloaded:
            Image(systemName: "arrow.down.circle.fill")
                .foregroundStyle(.tint)
                .accessibilityLabel("Downloaded")
        case .failed(_):
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(.red)
                .accessibilityLabel("Download failed")
        }
    }
}

/// A button with no chrome that still dims and eases in while pressed: a plain button gives no
/// feedback at all, and a tap should answer within the moment it lands.
struct PressedButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.65 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// A soft light sweeping across placeholder shapes while content loads.
private struct ShimmerModifier: ViewModifier {
    var active = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                if active && !reduceMotion {
                    GeometryReader { geometry in
                        LinearGradient(
                            colors: [.clear, Color.white.opacity(0.9), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: max(geometry.size.width * 0.6, 90))
                        .rotationEffect(.degrees(16))
                        .offset(x: phase * (geometry.size.width + 200))
                    }
                    .mask(content)
                    .allowsHitTesting(false)
                }
            }
            .onAppear {
                guard active, !reduceMotion else { return }
                phase = -0.4
                withAnimation(.linear(duration: 1.3).repeatForever(autoreverses: false)) {
                    phase = 1.2
                }
            }
            .accessibilityHidden(true)
    }
}

extension View {
    /// Sweeps a soft highlight over skeleton shapes while a screen loads.
    func shimmering(_ active: Bool = true) -> some View {
        modifier(ShimmerModifier(active: active))
    }
}

/// Cover-shaped placeholders while a catalogue loads: the space a cover will take is held from
/// the start, so nothing jumps when the titles arrive.
struct CoverPlaceholders: View {
    var count = 9

    var body: some View {
        MangaGrid {
            ForEach(0..<count, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.secondary.opacity(0.14))
                    .aspectRatio(2.0 / 3.0, contentMode: .fit)
            }
        }
        .shimmering()
        .accessibilityHidden(true)
    }
}

/// Chapter-shaped placeholder rows while a title's chapter list loads.
struct ChapterPlaceholders: View {
    var count = 6

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                VStack(alignment: .leading, spacing: 8 / 3) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.secondary.opacity(0.14))
                        .frame(width: index.isMultiple(of: 2) ? 170 : 140, height: 13)
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.secondary.opacity(0.1))
                        .frame(width: index.isMultiple(of: 3) ? 70 : 90, height: 11)
                }
                .padding(.vertical, 22 / 3)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .shimmering()
        .accessibilityHidden(true)
    }
}

/// Result-shaped placeholder rows while a search is still asking its sources.
struct SearchResultPlaceholders: View {
    var count = 5

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                HStack(spacing: Space.snug) {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(Color.secondary.opacity(0.14))
                        .frame(width: 42, height: 63)

                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.secondary.opacity(0.14))
                            .frame(width: index.isMultiple(of: 2) ? 180 : 140, height: 14)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.secondary.opacity(0.1))
                            .frame(width: 110, height: 11)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.vertical, 4)
            }
        }
        .shimmering()
        .accessibilityHidden(true)
    }
}
