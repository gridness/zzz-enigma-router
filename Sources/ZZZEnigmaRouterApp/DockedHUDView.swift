import SwiftUI
import ZZZEnigmaCore

/// Floating native macOS Liquid Glass companion HUD built for two-second controller glances.
/// Hosted inside `NSGlassEffectView` on macOS 26+ (or `NSVisualEffectView` on macOS 14–15).
/// Zero gradients and zero glass-on-glass nesting — inner controls use crisp semantic-tinted surfaces.
struct DockedHUDView: View {
    @ObservedObject var state: AppState
    @Environment(\.colorScheme) private var colorScheme
    let onToggleLock: () -> Void
    let onCloseHUD: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            headerSection
            mapSegmentedPicker
            summaryCapsules
            proportionalExtentBar
            minimapCard
                .frame(minHeight: 165, idealHeight: 196, maxHeight: 240)
            targetListSection
            footerBar
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(state.currentMap?.name ?? "Enigma Router")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                HStack(spacing: 6) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 7, height: 7)
                    Text(statusSubtitle)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                Button {
                    state.bossesOnly.toggle()
                } label: {
                    Label("Bosses", systemImage: EnemyCategory.boss.symbolName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(state.bossesOnly ? .white : .primary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            state.bossesOnly ? EnemyCategory.boss.themeColor : Color.primary.opacity(0.09),
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
                .help("Show Bosses only vs Bosses & Elites")

                Button(action: onCloseHUD) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 24, height: 24)
                        .background(Color.primary.opacity(0.09), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Hide HUD (⌥⌘H)")
            }
        }
    }

    private var statusDotColor: Color {
        if let t = state.matchingTransform {
            return t.confidence >= 0.55 ? EnigmaTheme.cleared : EnigmaTheme.player
        }
        return state.isGameRunning ? EnigmaTheme.player : Color(nsColor: .secondaryLabelColor)
    }

    private var statusSubtitle: String {
        if let t = state.matchingTransform {
            return String(format: "Locked %.0f%% · %.1f ms", t.confidence * 100, t.durationMs)
        }
        if state.isGameRunning {
            return state.isMapOpen ? "Manual map · \(state.currentMap?.version ?? "")" : "Waiting for map"
        }
        return "Manual HUD · \(state.currentMap?.version ?? "")"
    }

    // MARK: - Native Segmented Map Control

    private var mapSegmentedPicker: some View {
        Picker("Map", selection: $state.selectedMap) {
            Text("Janus").tag(MapSlug.janus)
            Text("Suburbs").tag(MapSlug.suburbs)
            Text("Darkwater").tag(MapSlug.darkwater)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    // MARK: - Semantic Tinted Summary Tiles (No Glass-on-Glass Nesting)

    private var summaryCapsules: some View {
        let bossGroupOn = state.enabledCategories.contains(.boss) || state.enabledCategories.contains(.bossSpecial)
        let cacophonyOn = !state.bossesOnly
            ? (state.enabledCategories.contains(.bossCacophony) || state.enabledCategories.contains(.eliteCacophony))
            : state.enabledCategories.contains(.bossCacophony)
        let eliteOn = !state.bossesOnly && state.enabledCategories.contains(.elite)

        return HStack(spacing: 8) {
            statTile(
                count: state.visibleStandardBossCount,
                title: "Bosses",
                symbol: EnemyCategory.boss.symbolName,
                tint: EnemyCategory.boss.themeColor,
                active: bossGroupOn
            ) {
                state.toggleCategoryGroup([.boss, .bossSpecial])
            }

            statTile(
                count: state.visibleCacophonyCount,
                title: "Cacophony",
                symbol: EnemyCategory.bossCacophony.symbolName,
                tint: EnemyCategory.bossCacophony.themeColor,
                active: cacophonyOn
            ) {
                state.toggleCategoryGroup([.bossCacophony, .eliteCacophony])
            }

            statTile(
                count: state.visibleStandardEliteCount,
                title: "Elites",
                symbol: EnemyCategory.elite.symbolName,
                tint: EnemyCategory.elite.themeColor,
                active: eliteOn
            ) {
                if state.bossesOnly {
                    state.bossesOnly = false
                    state.enabledCategories.insert(.elite)
                } else {
                    state.toggleCategory(.elite)
                }
            }
        }
    }

    private func statTile(
        count: Int,
        title: String,
        symbol: String,
        tint: Color,
        active: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let fillAlpha: Double = colorScheme == .dark ? 0.24 : 0.14
        let borderAlpha: Double = colorScheme == .dark ? 0.42 : 0.30
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)

        return Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(active ? tint : Color.primary.opacity(0.16))
                            .frame(width: 20, height: 20)
                        Image(systemName: symbol)
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(active ? .white : .secondary)
                    }
                    Spacer(minLength: 0)
                    Text("\(count)")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(active ? Color.primary : Color.secondary)
                }
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(active ? Color.primary : Color.secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                active ? tint.opacity(fillAlpha) : Color.primary.opacity(0.05),
                in: shape
            )
            .overlay(
                shape.strokeBorder(
                    active ? tint.opacity(borderAlpha) : EnigmaTheme.hairline.opacity(0.35),
                    lineWidth: 1
                )
            )
            .opacity(active ? 1.0 : 0.58)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Proportional Floor-Zone / Composition Extent Bar

    @ViewBuilder
    private var proportionalExtentBar: some View {
        let routes = state.currentRoutes
        let total = max(1, state.visibleStopCount)

        if routes.count > 1 {
            // Multi-floor map (Darkwater): distinct calm floor colors separate from Boss crimson & Elite amber
            VStack(alignment: .leading, spacing: 4) {
                GeometryReader { geo in
                    HStack(spacing: 3) {
                        ForEach(Array(routes.enumerated()), id: \.element.id) { idx, route in
                            let frac = CGFloat(route.stops.count) / CGFloat(total)
                            Capsule()
                                .fill(EnigmaTheme.floorZoneColor(index: idx))
                                .frame(width: max(8, (geo.size.width - CGFloat(routes.count - 1) * 3) * frac))
                        }
                    }
                }
                .frame(height: 6)

                HStack(spacing: 10) {
                    ForEach(Array(routes.enumerated()), id: \.element.id) { idx, route in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(EnigmaTheme.floorZoneColor(index: idx))
                                .frame(width: 6, height: 6)
                            Text("\(shortZoneName(route.zone.name)) \(route.stops.count)")
                                .font(.caption2.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }
            }
        } else {
            let bCount = state.visibleStandardBossCount
            let cCount = state.visibleCacophonyCount
            let eCount = state.visibleStandardEliteCount
            GeometryReader { geo in
                let gapCount = [bCount, cCount, eCount].filter { $0 > 0 }.count - 1
                let usable = max(1, geo.size.width - CGFloat(max(0, gapCount)) * 3)
                HStack(spacing: 3) {
                    if bCount > 0 {
                        Capsule()
                            .fill(EnemyCategory.boss.themeColor)
                            .frame(width: max(6, usable * CGFloat(bCount) / CGFloat(total)))
                    }
                    if cCount > 0 {
                        Capsule()
                            .fill(EnemyCategory.bossCacophony.themeColor)
                            .frame(width: max(6, usable * CGFloat(cCount) / CGFloat(total)))
                    }
                    if eCount > 0 {
                        Capsule()
                            .fill(EnemyCategory.elite.themeColor)
                            .frame(width: max(6, usable * CGFloat(eCount) / CGFloat(total)))
                    }
                }
            }
            .frame(height: 5)
        }
    }

    private func shortZoneName(_ name: String) -> String {
        if name.localizedCaseInsensitiveContains("energy") { return "Energy" }
        if name.localizedCaseInsensitiveContains("laboratory") { return "Lab" }
        if name.localizedCaseInsensitiveContains("shrine") { return "Shrine" }
        return name
    }

    // MARK: - Interactive Minimap (Clean Non-Overlapping Semantic Dots, Strictly Clipped)

    private var minimapCard: some View {
        GeometryReader { geo in
            if let map = state.currentMap {
                let fitted = aspectFit(
                    content: CGSize(width: map.width, height: map.height),
                    in: CGSize(width: max(1, geo.size.width - 12), height: max(1, geo.size.height - 12))
                )
                let offsetX = (geo.size.width - fitted.width) * 0.5
                let offsetY = (geo.size.height - fitted.height) * 0.5
                let mapRect = CGRect(x: offsetX, y: offsetY, width: fitted.width, height: fitted.height)
                let scaleX = fitted.width / map.width
                let scaleY = fitted.height / map.height
                let routes = state.currentRoutes
                let nextID = state.nextActiveStopID

                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.primary.opacity(0.06))

                    if let nsImg = state.mapImages[map.slug] {
                        Image(nsImage: nsImg)
                            .resizable()
                            .frame(width: fitted.width, height: fitted.height)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .position(x: mapRect.midX, y: mapRect.midY)
                    } else {
                        ProgressView("Caching \(map.name)…")
                            .controlSize(.small)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }

                    // Clipped strictly to the fitted map bounds so viewport rectangle never spills into gutter
                    Canvas { ctx, _ in
                        ctx.clip(to: Path(roundedRect: mapRect, cornerRadius: 10, style: .continuous))

                        if let t = state.matchingTransform {
                            let vp = MapPyramid.viewportCrop
                            let tl = t.unprojectFromNormalized(u: Double(vp.minX), v: Double(vp.minY))
                            let br = t.unprojectFromNormalized(u: Double(vp.maxX), v: Double(vp.maxY))
                            let rawRect = CGRect(
                                x: offsetX + tl.x * scaleX,
                                y: offsetY + tl.y * scaleY,
                                width: max(6, (br.x - tl.x) * scaleX),
                                height: max(6, (br.y - tl.y) * scaleY)
                            )
                            let clamped = rawRect.intersection(mapRect.insetBy(dx: 1.5, dy: 1.5))
                            if !clamped.isNull {
                                let vpPath = Path(roundedRect: clamped, cornerRadius: 4, style: .continuous)
                                ctx.stroke(vpPath, with: .color(.white.opacity(0.90)), style: StrokeStyle(lineWidth: 1.6, dash: [4, 3]))
                            }
                        }

                        if state.showRouteLine {
                            for route in routes where route.stops.count >= 2 {
                                var p = Path()
                                for (idx, stop) in route.stops.enumerated() {
                                    let pt = CGPoint(
                                        x: offsetX + stop.point.x * scaleX,
                                        y: offsetY + stop.point.y * scaleY
                                    )
                                    if idx == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                                }
                                ctx.stroke(p, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 3.0, lineCap: .round, lineJoin: .round))
                                ctx.stroke(p, with: .color(EnigmaTheme.routeAccent), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                            }
                        }

                        if let playerRef = state.matchingTransform?.playerRefPoint {
                            let px = offsetX + playerRef.x * scaleX
                            let py = offsetY + playerRef.y * scaleY
                            let r: CGFloat = 4.8
                            ctx.fill(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)), with: .color(EnigmaTheme.player))
                            ctx.stroke(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)), with: .color(.white), lineWidth: 1.6)
                        }
                    }

                    // Clean non-overlapping semantic markers (diamonds for Bosses, dots for Elites, ringed beacon for Next)
                    ForEach(routes) { route in
                        ForEach(route.stops) { stop in
                            let cleared = state.clearedPointIDs.contains(stop.point.id)
                            let isNext = !cleared && stop.point.id == nextID
                            let isBoss = stop.point.category.isBoss
                            let markerSize: CGFloat = cleared ? 7 : (isNext ? 11.5 : (isBoss ? 8.5 : 6.5))
                            let cx = offsetX + stop.point.x * scaleX
                            let cy = offsetY + stop.point.y * scaleY

                            Button {
                                state.toggleCleared(stop.point.id)
                            } label: {
                                ZStack {
                                    if isNext {
                                        Circle()
                                            .stroke(stop.point.category.themeColor, lineWidth: 2)
                                            .frame(width: 17, height: 17)
                                            .background(Circle().fill(.white.opacity(0.65)))
                                    }
                                    if isBoss {
                                        RoundedRectangle(cornerRadius: 2.2, style: .continuous)
                                            .fill(cleared ? EnigmaTheme.cleared : stop.point.category.themeColor)
                                            .frame(width: markerSize, height: markerSize)
                                            .rotationEffect(.degrees(45))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 2.2, style: .continuous)
                                                    .stroke(.white, lineWidth: 1.3)
                                                    .rotationEffect(.degrees(45))
                                            )
                                    } else {
                                        Circle()
                                            .fill(cleared ? EnigmaTheme.cleared : stop.point.category.themeColor)
                                            .frame(width: markerSize, height: markerSize)
                                            .overlay(Circle().stroke(.white, lineWidth: 1.2))
                                    }
                                }
                                .frame(width: 18, height: 18)
                                .contentShape(Circle())
                                .opacity(cleared ? 0.45 : 1.0)
                            }
                            .buttonStyle(.plain)
                            .position(x: cx, y: cy)
                            .help("#\(stop.order) · \(stop.point.detailSubtitle)")
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(EnigmaTheme.hairline.opacity(0.45), lineWidth: 0.75)
                )
            }
        }
    }

    // MARK: - Next Targets List (Lifted Next Row + Flat Hairline Neighbors, Zero Duplicate Labels)

    private var targetListSection: some View {
        let nextID = state.nextActiveStopID

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Next Targets")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(state.clearedVisibleCount) / \(state.visibleStopCount) cleared")
                    .font(.caption.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(state.currentRoutes) { route in
                        if state.currentRoutes.count > 1 {
                            Text(route.zone.name)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.top, 8)
                                .padding(.bottom, 4)
                                .padding(.leading, 4)
                        }

                        ForEach(Array(route.stops.enumerated()), id: \.element.id) { idx, stop in
                            let cleared = state.clearedPointIDs.contains(stop.point.id)
                            let isNext = !cleared && stop.point.id == nextID
                            targetRow(stop: stop, cleared: cleared, isNext: isNext)

                            if !isNext && idx < route.stops.count - 1 {
                                Divider()
                                    .padding(.leading, 42)
                                    .opacity(0.45)
                            }
                        }
                    }
                }
            }
        }
    }

    private func targetRow(stop: RouteStop, cleared: Bool, isNext: Bool) -> some View {
        let pt = stop.point
        let fillAlpha: Double = colorScheme == .dark ? 0.16 : 0.11

        return Button {
            state.toggleCleared(pt.id)
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    if pt.category.isBoss {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(cleared ? EnigmaTheme.cleared : pt.category.themeColor)
                            .frame(width: 22, height: 22)
                            .rotationEffect(.degrees(45))
                    } else {
                        Circle()
                            .fill(cleared ? EnigmaTheme.cleared : pt.category.themeColor)
                            .frame(width: 24, height: 24)
                    }
                    if cleared {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        Text("\(stop.order)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 26, height: 26)

                VStack(alignment: .leading, spacing: 1.5) {
                    HStack(spacing: 6) {
                        Text(pt.category.displayName)
                            .font(.system(size: 13, weight: isNext ? .semibold : .medium))
                            .foregroundStyle(cleared ? .secondary : .primary)
                            .strikethrough(cleared)
                        if isNext {
                            Text("Next")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1.5)
                                .background(pt.category.themeColor, in: Capsule())
                                .foregroundStyle(.white)
                        }
                    }
                    if let subtitle = rowMetadata(pt) {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 4)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, isNext ? 9 : 7)
            .background {
                if isNext {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(pt.category.themeColor.opacity(fillAlpha))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(pt.category.themeColor.opacity(0.45), lineWidth: 1)
                        )
                }
            }
            .padding(.vertical, isNext ? 3 : 0)
            .contentShape(Rectangle())
            .opacity(cleared ? 0.48 : 1.0)
        }
        .buttonStyle(.plain)
    }

    /// Single source of metadata per row (no duplicate trailing badge).
    private func rowMetadata(_ point: EnemyPoint) -> String? {
        var bits: [String] = []
        if let f = point.floorLabel { bits.append("Floor \(f)") }
        if let m = point.modifier { bits.append(m.hint) }
        if point.conditional { bits.append("Conditional spawn") }
        return bits.isEmpty ? nil : bits.joined(separator: " · ")
    }

    // MARK: - Isolated Footer (Destructive Reset Separated From Frequent Controls)

    private var footerBar: some View {
        let canReset = !state.clearedPointIDs.isEmpty
        return VStack(spacing: 8) {
            Divider()
            HStack {
                Button(action: onToggleLock) {
                    Label(
                        state.hudLockedClickThrough ? "Locked" : "Lock HUD",
                        systemImage: state.hudLockedClickThrough ? "lock.fill" : "lock.open"
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(state.hudLockedClickThrough ? .white : .primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        state.hudLockedClickThrough ? EnigmaTheme.routeAccent : Color.primary.opacity(0.09),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
                .help("Toggle click-through lock (⌥⌘L)")

                Spacer()

                Button(role: .destructive) {
                    state.resetRun()
                } label: {
                    Label("Reset Run", systemImage: "arrow.counterclockwise")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(canReset ? Color.white : Color.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            canReset ? EnigmaTheme.destructive : Color.primary.opacity(0.08),
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canReset)
                .opacity(canReset ? 1.0 : 0.65)
                .help("Clear checked targets for a new run (⌥⌘X)")
            }
        }
    }

    private func aspectFit(content: CGSize, in container: CGSize) -> CGSize {
        guard content.width > 0 && content.height > 0 else { return .zero }
        let s = min(container.width / content.width, container.height / content.height)
        return CGSize(width: content.width * s, height: content.height * s)
    }
}
