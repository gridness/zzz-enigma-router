import AppKit
import SwiftUI
import ZZZEnigmaCore

struct MenuBarPopoverView: View {
    @ObservedObject var state: AppState
    @ObservedObject var updater: UpdaterController
    @Environment(\.colorScheme) private var colorScheme
    let onForceRealign: () -> Void
    let onOpenScreenshotPreview: () -> Void
    let onQuit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 10) {
                Image(systemName: "scope")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(state.isGameRunning ? EnigmaTheme.routeAccent : .secondary)

                VStack(alignment: .leading, spacing: 1) {
                    Text("ZZZ Enigma Router")
                        .font(.headline)
                    HStack(spacing: 5) {
                        Circle()
                            .fill(state.isGameRunning ? (state.isMapOpen ? EnigmaTheme.cleared : EnigmaTheme.player) : Color(nsColor: .secondaryLabelColor))
                            .frame(width: 7, height: 7)
                        Text(state.gameWindowTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
            }

            if !state.hasScreenCapturePermission {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("Screen Recording permission is required to read the PlayCover map.")
                        .font(.caption)
                    Spacer()
                    Button("Grant") {
                        CGRequestScreenCaptureAccess()
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .nativeGlassButton(prominent: true)
                    .controlSize(.small)
                }
                .padding(10)
                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Divider()

            // Primary Controls (5 core switches, consistent native switch style)
            VStack(alignment: .leading, spacing: 7) {
                Text("Overlays")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                switchRow("Aligned Map Overlay", shortcut: "⌥⌘M", isOn: $state.showAlignedOverlay)
                switchRow("Docked Companion HUD", shortcut: "⌥⌘H", isOn: $state.showDockedHUD)
                switchRow("Auto-show on map open", shortcut: "⌥⌘A", isOn: $state.autoDetectMapOpen)
                switchRow("Bosses Only", shortcut: nil, isOn: $state.bossesOnly)
                switchRow("Lock HUD Click-Through", shortcut: "⌥⌘L", isOn: $state.hudLockedClickThrough)
            }

            Divider()

            // Map & Target Category Filters
            VStack(alignment: .leading, spacing: 8) {
                Text("Map & Targets")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Picker("Map", selection: $state.selectedMap) {
                    Text("Janus").tag(MapSlug.janus)
                    Text("Suburbs").tag(MapSlug.suburbs)
                    Text("Darkwater").tag(MapSlug.darkwater)
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                let fillAlpha: Double = colorScheme == .dark ? 0.24 : 0.14
                let borderAlpha: Double = colorScheme == .dark ? 0.44 : 0.30

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 6)], spacing: 6) {
                    ForEach(EnemyCategory.allCases) { cat in
                        let on = state.enabledCategories.contains(cat) && (!state.bossesOnly || cat.isBoss)
                        Button {
                            state.toggleCategory(cat)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: cat.symbolName)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(on ? cat.themeColor : .secondary)
                                Text(cat.pillLabel)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(on ? .primary : .secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .padding(.horizontal, 6)
                            .background(
                                on ? cat.themeColor.opacity(fillAlpha) : Color.primary.opacity(0.05),
                                in: Capsule()
                            )
                            .overlay(
                                Capsule().strokeBorder(
                                    on ? cat.themeColor.opacity(borderAlpha) : EnigmaTheme.hairline.opacity(0.35),
                                    lineWidth: 1
                                )
                            )
                            .opacity(on ? 1.0 : 0.58)
                        }
                        .buttonStyle(.plain)
                        .help(cat.displayName)
                    }
                }
            }

            // Secondary Display Options tucked under progressive disclosure
            DisclosureGroup("Display Options", isExpanded: $state.showDisplayOptions) {
                VStack(alignment: .leading, spacing: 7) {
                    switchRow("Draw Route Ribbon", shortcut: nil, isOn: $state.showRouteLine)
                    switchRow("Anchor Route to Player", shortcut: nil, isOn: $state.anchorRouteToPlayer)
                    switchRow("Floor & Modifier Tags", shortcut: nil, isOn: $state.showBadges)
                    if updater.isAvailable {
                        switchRow("Automatic App Updates", shortcut: nil, isOn: $updater.automaticallyChecksForUpdates)
                    }

                    HStack(spacing: 8) {
                        Text("Overlay Opacity")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Slider(value: $state.overlayOpacity, in: 0.35...1.0)
                        Text("\(Int(round(state.overlayOpacity * 100)))%")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 36, alignment: .trailing)
                    }
                    .padding(.top, 2)
                }
                .padding(.top, 6)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

            Divider()

            // Actions & Data Sync
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Button("Re-align", action: onForceRealign)
                        .nativeGlassButton()
                        .controlSize(.small)
                        .help("Force re-alignment (⌥⌘R)")

                    Button("Test Screenshot…", action: onOpenScreenshotPreview)
                        .nativeGlassButton()
                        .controlSize(.small)

                    Spacer()

                    Button("Reset Run", role: .destructive) {
                        state.resetRun()
                    }
                    .nativeGlassButton()
                    .controlSize(.small)
                    .disabled(state.clearedPointIDs.isEmpty)
                    .help("Clear run progress (⌥⌘X)")
                }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Data: \(state.syncStatus)")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(String(format: "Maps %d/3 · OCR %.0f ms · Align %.1f ms", state.mapsLoadedCount, state.lastOcrMs, state.lastAlignMs))
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        Task { await state.refreshFromGitHub(silent: false) }
                    } label: {
                        if state.isSyncing {
                            ProgressView().controlSize(.small)
                        } else {
                            Text("Sync GitHub")
                        }
                    }
                    .nativeGlassButton()
                    .controlSize(.small)
                    .disabled(state.isSyncing)
                }
            }

            Divider()

            HStack {
                Text("v\(AppVersion.current) · @KELZERO · knowaboo.com")
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Spacer()
                if updater.isAvailable {
                    Button("Updates…") {
                        updater.checkForUpdates()
                    }
                    .buttonStyle(.plain)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(updater.canCheckForUpdates ? EnigmaTheme.routeAccent : .secondary)
                    .disabled(!updater.canCheckForUpdates)
                    .padding(.trailing, 8)
                }
                Button("Quit", action: onQuit)
                    .buttonStyle(.plain)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
            }
        }
        .padding(14)
        .frame(width: 344)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func switchRow(_ title: String, shortcut: String?, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 12.5))
                .foregroundStyle(.primary)
            if let shortcut {
                Text(shortcut)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
        }
    }
}
