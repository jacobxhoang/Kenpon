//
//  AboutLegalViews.swift
//  Tachidoku
//
//  The Privacy Policy and Open Source Licenses pages opened from About.
//

import SwiftUI

// MARK: - Privacy Policy

struct PrivacyPolicyView: View {
    @Environment(\.appTheme) private var theme

    private static let sections: [(title: String, paragraphs: [String])] = [
        (
            "What stays on your device",
            [
                "Your library, reading progress, history, bookmarks, categories, settings, downloaded chapters, backups, cached images and extension data are stored on your device. Tachidoku has no account and no server operated by the developer."
            ]
        ),
        (
            "Network connections",
            [
                "Tachidoku connects to the sources, extension repositories and media servers you add to load catalogues, covers, pages, chapters and updates. Like any website request, those servers see your IP address and what was requested, and their own privacy policies apply.",
                "Images and video are loaded directly from the source or media server you choose. Pages opened for bot checks are shown in the app's browser, and cookies are stored on your device.",
                "Extension repositories are contacted when you add a repository or check for extension updates."
            ]
        ),
        (
            "Tracking services",
            [
                "If you link a MyAnimeList or AniList account, Tachidoku sends your sign-in requests, progress and scores directly to that service. Sign-in tokens are stored on your device and are removed when you unlink the service or delete the app."
            ]
        ),
        (
            "Face ID and passcode",
            [
                "When Library or History is locked, iOS asks for Face ID or your passcode through LocalAuthentication. Face ID data stays on your device and is handled by iOS; Tachidoku only receives whether authentication succeeded."
            ]
        ),
        (
            "Extensions and logs",
            [
                "Extensions run on your device and can contact the websites they support under their own privacy practices.",
                "Event logs stay on your device unless you export them from Settings → Advanced. They can include extension names, addresses and technical error details."
            ]
        ),
        (
            "What Tachidoku does not do",
            [
                "Tachidoku has no advertising, analytics or crash-reporting SDKs, and no cross-app or cross-site tracking. Nothing is sold or sent to the developer."
            ]
        ),
        (
            "Changes to this policy",
            [
                "This policy is updated as Tachidoku changes; the current version is always available on this screen."
            ]
        )
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Tachidoku is made to keep your reading private. Most of what the app knows stays on your device.")
                    .font(.callout)
                    .foregroundStyle(theme.onSurfaceVariant)

                ForEach(Array(Self.sections.enumerated()), id: \.offset) { _, section in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(section.title)
                            .font(.headline)
                            .foregroundStyle(theme.onBackground)
                        ForEach(Array(section.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                            Text(paragraph)
                                .font(.body)
                                .foregroundStyle(theme.onBackground)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .themedScreenBackground()
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
        .textSelection(.enabled)
    }
}

// MARK: - Open Source Licenses

struct OpenSourceLicensesView: View {
    var body: some View {
        List {
            Group {
                Section("Credits") {
                    licenseRow("Aidoku", "GPL-3.0", resource: LicenseFiles.gpl3)
                    licenseRow("Shirox", "PolyForm Noncommercial 1.0.0", resource: LicenseFiles.polyForm)
                }

                Section("Embedded runtime") {
                    licenseRow(
                        "OpenJDK",
                        "GPL-2.0 with Classpath Exception",
                        resource: LicenseFiles.gpl2,
                        extraResources: [LicenseFiles.classpathException]
                    )
                }

                Section("Extension host") {
                    licenseRow("Kotlin standard library and kotlinx.serialization", "Apache-2.0", resource: LicenseFiles.apache)
                    licenseRow("OkHttp and Okio", "Apache-2.0", resource: LicenseFiles.apache)
                    licenseRow("RxJava", "Apache-2.0", resource: LicenseFiles.apache)
                    licenseRow("jsoup", "MIT", resource: LicenseFiles.mit)
                    licenseRow("Mozilla Rhino", "MPL-2.0", resource: LicenseFiles.mpl)
                    licenseRow("NanoHTTPD", "BSD-3-Clause", resource: LicenseFiles.bsd3)
                    licenseRow("ASM", "BSD-3-Clause", resource: LicenseFiles.bsd3)
                    licenseRow("Aircompressor", "Apache-2.0", resource: LicenseFiles.apache)
                    licenseRow("APK Signature Scheme (apksig)", "Apache-2.0", resource: LicenseFiles.apache)
                    licenseRow("Android SDK stubs", "Apache-2.0", resource: LicenseFiles.apache)
                }

                Section("JavaScript runtime") {
                    NavigationLink {
                        JavaScriptLicensesView()
                    } label: {
                        LabeledContent("Bundled libraries") {
                            Text("Full notices")
                        }
                    }
                }
            }
            .themedListRow()
        }
        .themedScreenBackground()
        .navigationTitle("Open Source Licenses")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func licenseRow(
        _ name: String,
        _ license: String,
        resource: String,
        extraResources: [String] = []
    ) -> some View {
        NavigationLink {
            LicenseDetailView(
                title: name,
                license: license,
                resources: [resource] + extraResources
            )
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                Text(license)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// The license texts bundled with the app, read from their resource files.
private enum LicenseFiles {
    static let apache = "License-Apache-2.0"
    static let mit = "License-MIT"
    static let mpl = "License-MPL-2.0"
    static let bsd3 = "License-BSD-3-Clause"
    static let gpl3 = "License-GPL-3.0"
    static let gpl2 = "License-GPL-2.0"
    static let classpathException = "License-Classpath-exception-2.0"
    static let polyForm = "License-PolyForm-Noncommercial-1.0.0"
}

/// The full license text of one component, opened from Open Source Licenses.
private struct LicenseDetailView: View {
    let title: String
    let license: String
    let resources: [String]

    @Environment(\.appTheme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(theme.onBackground)
                    Text(license)
                        .font(.subheadline)
                        .foregroundStyle(theme.onSurfaceVariant)
                }

                ForEach(resources, id: \.self) { resource in
                    Text(Self.text(for: resource))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(theme.onBackground)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .themedScreenBackground()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private static func text(for resource: String) -> String {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return "The license text could not be loaded."
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// The license header of the bundled JavaScript runtime, read from the resource itself.
private struct JavaScriptLicensesView: View {
    @Environment(\.appTheme) private var theme

    private static let notices: String = {
        guard let url = Bundle.main.url(forResource: "ModuleRuntime.js", withExtension: "txt"),
              let script = try? String(contentsOf: url, encoding: .utf8),
              let end = script.range(of: "*/") else {
            return "The license notices could not be loaded."
        }
        return String(script[..<end.lowerBound])
            .replacingOccurrences(of: "/*", with: "", options: .anchored)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }()

    var body: some View {
        ScrollView {
            Text(Self.notices)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(theme.onBackground)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
        }
        .themedScreenBackground()
        .navigationTitle("JavaScript Libraries")
        .navigationBarTitleDisplayMode(.inline)
    }
}
