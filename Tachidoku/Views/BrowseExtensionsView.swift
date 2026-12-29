//
//  BrowseExtensionsView.swift
//  Tachidoku
//
//  Browse's Extensions tab: the installed extensions with their language and a Settings link
//  into each one's page.
//

import SwiftUI
import UIKit

struct BrowseExtensionsView: View {
    @Environment(AppStore.self) private var store

    @State private var settingsTarget: InstalledExtensionItem?

    var body: some View {
        List {
            if !installedItems.isEmpty {
                Section {
                    ForEach(installedItems) { item in
                        installedRow(item)
                    }
                } header: {
                    Text("Installed")
                }
                .themedListRow()
            } else {
                ContentUnavailableView {
                    Label("No extensions installed", systemImage: "puzzlepiece.extension")
                } description: {
                    Text("Install extensions in Settings → Extensions to see them here.")
                }
                .listRowBackground(Color.clear)
            }
        }
        .scrollContentBackground(.hidden)
        .navigationDestination(item: $settingsTarget) { item in
            ExtensionSettingsView(item: item)
        }
    }

    // MARK: - Installed

    private var installedItems: [InstalledExtensionItem] {
        var items: [InstalledExtensionItem] = []
        var seen = Set<String>()
        for host in store.hostInstalled {
            seen.insert(host.packageName)
            items.append(installedItem(
                packageName: host.packageName,
                name: host.name,
                version: host.versionName,
                host: host,
                local: store.extensionStore.extensions.first { $0.packageName == host.packageName },
                isNSFW: host.nsfw
            ))
        }
        for local in store.extensionStore.extensions where !seen.contains(local.packageName) {
            items.append(installedItem(
                packageName: local.packageName,
                name: local.displayName,
                version: local.versionName,
                host: nil,
                local: local,
                isNSFW: false
            ))
        }
        return items.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private func installedItem(
        packageName: String,
        name: String,
        version: String,
        host: YomuInstalled?,
        local: InstalledExtension?,
        isNSFW: Bool
    ) -> InstalledExtensionItem {
        let match = store.extensionRepositories.entry(for: packageName)
        let language = installedLanguage(packageName: packageName, repoEntry: match?.entry)
        let format: String
        if let local, !local.fileName.isEmpty,
           case let fileType = URL(fileURLWithPath: local.fileName).pathExtension.uppercased(),
           !fileType.isEmpty {
            format = fileType
        } else if let entry = match?.entry {
            format = entry.jarURL != nil ? "JAR" : "APK"
        } else {
            format = "APK"
        }
        let icon = store.iconURL(
            forPackage: packageName,
            repoBaseURL: host?.repoBaseUrl ?? match?.repository.urlString
        ) ?? match?.entry.iconURL
        return InstalledExtensionItem(
            packageName: packageName,
            name: name,
            version: version.isEmpty ? "—" : version,
            languageLabel: language,
            format: format,
            isNSFW: isNSFW,
            repository: match?.repository,
            host: host,
            local: local,
            iconURL: icon
        )
    }

    private func installedLanguage(packageName: String, repoEntry: RepositoryExtension?) -> String {
        if let raw = repoEntry?.language, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return ExtensionLanguage.displayName(raw)
        }
        let languages = store.sourceSummaries
            .filter { $0.packageName == packageName }
            .map(\.language)
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        if languages.contains(where: ExtensionLanguage.isMultiLanguage) { return "Multi" }
        let bases = Set(languages.map(ExtensionLanguage.baseCode))
        if bases.count > 1 { return "Multi" }
        if let code = bases.first, !code.isEmpty { return ExtensionLanguage.name(code) }
        return ""
    }

    private func installedRow(_ item: InstalledExtensionItem) -> some View {
        HStack(spacing: 12) {
            ExtensionAvatar(local: item.local, iconURL: item.iconURL, size: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.headline)
                    .lineLimit(2)
                if !item.languageLabel.isEmpty {
                    Text(item.languageLabel)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            Button("Settings") {
                settingsTarget = item
            }
            .buttonStyle(.borderless)
            .font(.subheadline.weight(.medium))
            .frame(minHeight: 44)
            .accessibilityLabel("\(item.name) settings")
        }
        .padding(.vertical, 2)
    }
}

private struct InstalledExtensionItem: Identifiable, Hashable {
    let packageName: String
    let name: String
    let version: String
    let languageLabel: String
    let format: String
    let isNSFW: Bool
    let repository: ExtensionRepositories.Repository?
    let host: YomuInstalled?
    let local: InstalledExtension?
    let iconURL: URL?

    var id: String { packageName }
}

/// One extension's page, opened from the Settings link on its row: its icon, version, language
/// and package format, buttons to remove or update it, and its sources with their own settings
/// gear and pin.
private struct ExtensionSettingsView: View {
    let item: InstalledExtensionItem

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme

    @State private var settingsSourceID: String?
    @State private var confirmsRemove = false
    @State private var isWorking = false
    @State private var errorMessage: String?
    @State private var showsHelp = false

    private var sources: [SourceSummary] {
        store.sourceSummaries
            .filter { $0.packageName == item.packageName }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private var updateTotal: (repository: ExtensionRepositories.Repository, entry: RepositoryExtension)? {
        guard let host = item.host else { return nil }
        return store.update(for: host)
    }

    var body: some View {
        List {
            Section {
                header
                    .listRowBackground(Color.clear)
            }

            Section {
                if sources.isEmpty {
                    Text("This extension provides no sources yet.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sources) { source in
                        sourceRow(source)
                    }
                }
            }
            .themedListRow()
        }
        .scrollContentBackground(.hidden)
        .themedScreenBackground()
        .navigationTitle("Extensions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsHelp = true
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .accessibilityLabel("About extension settings")
            }
        }
        .sheet(isPresented: Binding(
            get: { settingsSourceID != nil },
            set: { if !$0 { settingsSourceID = nil } }
        )) {
            if let settingsSourceID {
                SourcePreferencesView(sourceID: settingsSourceID)
            }
        }
        .alert("Remove \(item.name)?", isPresented: $confirmsRemove) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { remove() }
        } message: {
            Text("Its sources leave Browse. Its titles stay in your library.")
        }
        .alert(
            "Could not finish that",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .alert("Extension settings", isPresented: $showsHelp) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("A source’s gear opens its own settings, the pin keeps it at the top of Browse, and Remove uninstalls the extension.")
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            ExtensionAvatar(local: item.local, iconURL: item.iconURL, size: 86)

            Text(item.name)
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)

            Text(item.packageName)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)

            HStack(alignment: .top, spacing: 8) {
                stat(title: "Version", value: item.version)
                stat(title: "Language", value: item.languageLabel.isEmpty ? "—" : item.languageLabel)
                stat(title: "Package format", value: item.format)
            }
            .padding(.top, 6)

            HStack(spacing: 12) {
                Button {
                    confirmsRemove = true
                } label: {
                    Text("Remove")
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.bordered)
                .disabled(isWorking)

                if updateTotal != nil {
                    Button {
                        update()
                    } label: {
                        HStack(spacing: 6) {
                            if isWorking { ProgressView().controlSize(.small) }
                            Text("Update")
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isWorking)
                }
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private func stat(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func sourceRow(_ source: SourceSummary) -> some View {
        let pinned = store.isSourcePinned(source.id)
        let language = ExtensionLanguage.displayName(source.language)
        return HStack(spacing: 10) {
            ExtensionAvatar(local: item.local, iconURL: item.iconURL, size: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(source.name)
                    .font(.body)
                    .lineLimit(2)
                if !language.isEmpty {
                    Text(language)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            Button {
                settingsSourceID = source.id
            } label: {
                Image(systemName: "gearshape")
                    .font(.title3)
                    .foregroundStyle(theme.onSurfaceVariant)
                    .frame(width: 36, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("\(source.name) settings")

            Button {
                store.setSourcePinned(source.id, pinned: !pinned)
            } label: {
                Image(systemName: pinned ? "pin.fill" : "pin")
                    .font(.title3)
                    .foregroundStyle(pinned ? theme.primary : theme.onSurfaceVariant)
                    .frame(width: 36, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(pinned ? "Unpin \(source.name)" : "Pin \(source.name)")

            if item.isNSFW {
                Image(systemName: "exclamationmark.circle")
                    .font(.title3)
                    .foregroundStyle(theme.onSurfaceVariant)
                    .frame(width: 28, height: 44)
                    .accessibilityLabel("18+")
            }
        }
        .swipeActions(edge: .trailing) {
            Button(pinned ? "Unpin" : "Pin", systemImage: pinned ? "pin.slash" : "pin") {
                store.setSourcePinned(source.id, pinned: !pinned)
            }
        }
    }

    private func remove() {
        guard !isWorking else { return }
        isWorking = true
        Task {
            if let host = item.host, ExtensionRuntime.shared.isBundled {
                await store.removeHostExtension(host)
            } else if let local = item.local {
                store.extensionStore.remove(local)
            }
            await store.refreshHost()
            isWorking = false
            dismiss()
        }
    }

    private func update() {
        guard let host = item.host, !isWorking else { return }
        isWorking = true
        Task {
            do {
                try await store.updateHostExtension(host)
                isWorking = false
                dismiss()
            } catch {
                errorMessage = UserFacingError.message(
                    for: error,
                    fallback: "Couldn't update this extension. Check your connection and try again."
                )
                isWorking = false
            }
        }
    }
}

/// An extension's icon: the package's own picture when it is installed, else the repository's.
private struct ExtensionAvatar: View {
    let local: InstalledExtension?
    let iconURL: URL?
    var size: CGFloat = 42

    @Environment(AppStore.self) private var store

    var body: some View {
        Group {
            if let local, let image = store.extensionStore.iconImage(for: local) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ExtensionIcon(url: iconURL, size: size)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        .accessibilityHidden(true)
    }
}
