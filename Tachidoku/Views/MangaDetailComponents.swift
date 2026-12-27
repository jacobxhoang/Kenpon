//
//  MangaDetailComponents.swift
//  Yomu
//
//  The small pieces around the title page: the header's label pills and action
//  buttons, the in-app browser, the tracking sheet and the measuring keys for the
//  summary.
//

import SwiftUI
import WebKit

/// The seasons list on an anime title's page: loading, error with retry, or the season rows.
struct MangaSeasonsSection: View {
    let seasons: [Manga]
    let isLoading: Bool
    let isLoadingSeasons: Bool
    let error: String?
    let source: (any MangaSource)?
    var transitionNamespace: Namespace.ID? = nil
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.snug) {
                Text(seasons.isEmpty ? "Seasons" : (seasons.count == 1 ? "1 season" : "\(seasons.count) seasons"))
                    .font(.headline)

                Spacer()

                if isLoadingSeasons && !seasons.isEmpty {
                    ProgressView()
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 10)

            if let error {
                VStack(alignment: .leading, spacing: 8) {
                    Label {
                        Text("Seasons could not be loaded")
                            .foregroundStyle(.primary)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                    .font(.subheadline.weight(.medium))
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button("Try again") {
                        onRetry()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .frame(minHeight: 44)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            } else if isLoadingSeasons && seasons.isEmpty {
                ChapterPlaceholders(count: 4)
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
            } else if !isLoading && seasons.isEmpty {
                Text("This source returned no seasons.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
            } else {
                DetailListDivider()
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(seasons) { season in
                        NavigationLink {
                            MangaDetailView(manga: season, transitionNamespace: transitionNamespace)
                        } label: {
                            seasonRow(season)
                        }
                        .buttonStyle(PressedButtonStyle())
                        DetailListDivider()
                    }
                }
                Color.clear.frame(height: 28)
            }
        }
    }

    private func seasonRow(_ season: Manga) -> some View {
        HStack(spacing: 8) {
            MangaCover(manga: season, source: source, cornerRadius: 4)
                .frame(width: 40)
                .modifier(CoverZoomSource(id: season.id, namespace: transitionNamespace))

            VStack(alignment: .leading, spacing: 8 / 3) {
                Text(season.title)
                    .font(.system(size: 16))
                    .lineLimit(1)
                    .multilineTextAlignment(.leading)
                if let number = season.seasonNumber,
                   !season.title.localizedCaseInsensitiveContains("season") {
                    Text(seasonText(number))
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22 / 3)
        .contentShape(Rectangle())
    }

    private func seasonText(_ number: Double) -> String {
        if number.isFinite, number >= 0, number < 9_000_000_000_000_000,
           abs(number.rounded() - number) < 0.001 {
            return "Season \(Int(number.rounded()))"
        }
        return "Season \(number.formatted(.number.precision(.fractionLength(1))))"
    }
}

struct FullSummaryHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct LimitedSummaryHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// A small label in the details header: the status, the kind, the source.
struct DetailLabelPill: View {
    let text: String
    var background: Color? = nil

    var body: some View {
        Text(text)
            .lineLimit(1)
            .foregroundStyle(.secondary)
            .font(.caption2)
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .background(background ?? Color(uiColor: .tertiarySystemFill))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

/// The full-width line Aidoku draws between the title details and its chapter rows.
struct DetailListDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color(uiColor: .separator))
            .frame(height: 1)
    }
}

/// Marks a cover as the source of the zoom transition into its title page.
struct CoverZoomSource: ViewModifier {
    let id: String
    let namespace: Namespace.ID?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let namespace {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}

/// Gives a title page the zoom transition from the cover that opened it.
struct CoverZoomDestination: ViewModifier {
    let id: String
    let namespace: Namespace.ID?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let namespace {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}

/// The action buttons of the details header, laid out the way Aidoku draws them:
/// filled with the accent when selected, a soft fill otherwise.
struct DetailActionButtonStyle: ButtonStyle {
    var selected = false
    var primary: Color = .accentColor

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(selected ? Color.white : primary)
            .opacity(configuration.isPressed ? 0.4 : 1)
            .font(.system(size: 16, weight: .semibold))
            .frame(width: 40, height: 32)
            .background(selected ? primary : Color(uiColor: .secondarySystemFill))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .contentShape(Rectangle())
    }
}

/// A site opened for real inside the app: the same WebKit cookie store, user agent and
/// session the extension's own checks use, so signing in here signs the source in too.
struct SafariView: View {
    let url: URL

    @Environment(\.dismiss) private var dismiss
    @State private var handle = BrowserHandle()

    var body: some View {
        NavigationStack {
            BrowserWebView(url: url, handle: handle)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(url.host ?? "Browser")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            handle.webView?.stopLoading()
                            Task { await ExtensionStore.shared.importWebViewCookiesToHost() }
                            dismiss()
                        }
                    }
                    ToolbarItemGroup(placement: .bottomBar) {
                        Button {
                            handle.webView?.goBack()
                        } label: {
                            Image(systemName: "chevron.left")
                        }
                        .accessibilityLabel("Back")

                        Button {
                            handle.webView?.goForward()
                        } label: {
                            Image(systemName: "chevron.right")
                        }
                        .accessibilityLabel("Forward")

                        Spacer()

                        Button {
                            handle.webView?.reload()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .accessibilityLabel("Reload")
                    }
                }
                .onDisappear {
                    Task { await ExtensionStore.shared.importWebViewCookiesToHost() }
                }
        }
    }
}

private final class BrowserHandle {
    weak var webView: WKWebView?
}

private struct BrowserWebView: UIViewRepresentable {
    let url: URL
    let handle: BrowserHandle

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.customUserAgent = ExtensionStore.shared.userAgent
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        handle.webView = webView

        var request = URLRequest(url: url)
        request.setValue(ExtensionStore.shared.userAgent, forHTTPHeaderField: "User-Agent")
        let cookies = WebCookieStore.shared.cookies(for: url).compactMap(\.httpCookie)
        if cookies.isEmpty {
            webView.load(request)
        } else {
            let store = configuration.websiteDataStore.httpCookieStore
            let group = DispatchGroup()
            for cookie in cookies {
                group.enter()
                store.setCookie(cookie) { group.leave() }
            }
            group.notify(queue: .main) { webView.load(request) }
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { await ExtensionStore.shared.importWebViewCookiesToHost() }
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            webView.load(navigationAction.request)
            return nil
        }
    }
}

/// Progress on MyAnimeList and AniList for a title, opened from the tracker button of its page.
struct MangaTrackingSheet: View {
    let manga: Manga

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var linkingService: TrackerService?

    var body: some View {
        NavigationStack {
            List {
                ForEach(TrackerService.allCases) { service in
                    let link = store.trackerLink(for: manga, service: service)
                    HStack(spacing: 12) {
                        Image(systemName: service.symbol)
                            .foregroundStyle(.tint)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(service.title)
                            Text(link?.summary ?? (store.trackers.isSignedIn(service) ? "Not linked" : "Sign in to track progress"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 8)
                        Button(link == nil ? "Link" : "Manage") {
                            linkingService = service
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                        .frame(minHeight: 44)
                    }
                    .frame(minHeight: 44)
                    .themedListRow()
                }
            }
            .themedScreenBackground()
            .navigationTitle("Tracking")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $linkingService) { service in
                TrackerLinkView(manga: manga, service: service)
            }
        }
        .presentationDetents([.medium])
    }
}
