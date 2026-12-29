import SwiftUI
import ZZZEnigmaCore

/// Transparent click-through overlay projected directly over ZZZ's live in-game map viewport.
/// Uses native macOS Liquid Glass for the floating lock capsule and flat, high-contrast vector
/// pins (rounded-diamonds for Bosses, circles for Elites, screen-space de-conflicted).
struct AlignedOverlayView: View {
    @ObservedObject var state: AppState
    @Environment(\.colorScheme) private var colorScheme
    var transformOverride: MapTransform? = nil

    private var activeTransform: MapTransform? {
        transformOverride ?? state.liveTransform
    }

    private struct PlacedPin {
        let stop: RouteStop
        let trueCenter: CGPoint
        var displayCenter: CGPoint
        let isCleared: Bool
        let isNext: Bool
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let clipRect = CGRect(
                x: w * 0.015,
                y: h * 0.125,
                width: w * 0.695,
                height: h * 0.745
            )

            ZStack(alignment: .topLeading) {
                if let transform = activeTransform {
                    let routes = state.currentRoutes
                    let nextID = state.nextActiveStopID

                    Canvas { ctx, size in
                        ctx.clip(to: Path(clipRect))

                        if state.showRouteLine {
                            drawRoutes(
                                ctx: &ctx,
                                routes: routes,
                                transform: transform,
                                canvasSize: size
                            )
                        }

                        let placed = layoutPins(
                            routes: routes,
                            nextActiveID: nextID,
                            transform: transform,
                            canvasSize: size,
                            clipRect: clipRect
                        )
                        drawPins(ctx: &ctx, placed: placed, clipRect: clipRect)
                    }
                    .opacity(state.overlayOpacity)

                    lockStatusPill(transform: transform)
                        .padding(.leading, clipRect.minX + 12)
                        .padding(.top, clipRect.minY + 10)
                }
            }
            .frame(width: w, height: h)
        }
        .allowsHitTesting(false)
    }

    private func layoutPins(
        routes: [ZoneRoute],
        nextActiveID: Int?,
        transform: MapTransform,
        canvasSize: CGSize,
        clipRect: CGRect
    ) -> [PlacedPin] {
        var pins: [PlacedPin] = []
        for route in routes {
            for stop in route.stops {
                let norm = transform.projectToNormalized(refX: stop.point.x, refY: stop.point.y)
                let pt = CGPoint(x: norm.x * canvasSize.width, y: norm.y * canvasSize.height)
                guard clipRect.insetBy(dx: -30, dy: -30).contains(pt) else { continue }
                let cleared = state.clearedPointIDs.contains(stop.point.id)
                let isNext = !cleared && stop.point.id == nextActiveID
                pins.append(PlacedPin(stop: stop, trueCenter: pt, displayCenter: pt, isCleared: cleared, isNext: isNext))
            }
        }

        // Deterministic screen-space repulsion pass so stacked multi-floor pins (e.g., F1/F2) never occlude each other.
        let minSpacing: CGFloat = 30
        for _ in 0..<8 {
            for i in 0..<pins.count {
                for j in (i + 1)..<pins.count {
                    let dx = pins[j].displayCenter.x - pins[i].displayCenter.x
                    let dy = pins[j].displayCenter.y - pins[i].displayCenter.y
                    let dist = hypot(dx, dy)
                    if dist < minSpacing {
                        let ux: CGFloat
                        let uy: CGFloat
                        if dist < 0.01 {
                            ux = 1
                            uy = 0
                        } else {
                            ux = dx / dist
                            uy = dy / dist
                        }
                        let push = (minSpacing - dist) * 0.52
                        pins[i].displayCenter.x -= ux * push
                        pins[i].displayCenter.y -= uy * push
                        pins[j].displayCenter.x += ux * push
                        pins[j].displayCenter.y += uy * push
                    }
                }
            }
        }

        // Keep pins within the visible viewport margin and gently clear of bottom-left controller prompts
        let controllerPromptBox = CGRect(
            x: clipRect.minX,
            y: clipRect.maxY - 96,
            width: 145,
            height: 96
        )
        for idx in pins.indices {
            var p = pins[idx].displayCenter
            if controllerPromptBox.contains(p) {
                p.y = min(p.y, controllerPromptBox.minY - 12)
            }
            p.x = max(clipRect.minX + 20, min(clipRect.maxX - 20, p.x))
            p.y = max(clipRect.minY + 46, min(clipRect.maxY - 26, p.y))
            pins[idx].displayCenter = p
        }

        return pins
    }

    private func drawRoutes(
        ctx: inout GraphicsContext,
        routes: [ZoneRoute],
        transform: MapTransform,
        canvasSize: CGSize
    ) {
        let routeColor = EnigmaTheme.routeAccent

        if state.anchorRouteToPlayer, let playerRef = transform.playerRefPoint {
            let pNorm = transform.projectToNormalized(refX: playerRef.x, refY: playerRef.y)
            let pScreen = CGPoint(x: pNorm.x * canvasSize.width, y: pNorm.y * canvasSize.height)
            let playerZoneRoute = routes.first { route in
                playerRef.x >= route.zone.minX - 60 && playerRef.x <= route.zone.maxX + 60
            } ?? routes.first
            if let nextStop = playerZoneRoute?.stops.first(where: { !state.clearedPointIDs.contains($0.point.id) }) {
                let tNorm = transform.projectToNormalized(refX: nextStop.point.x, refY: nextStop.point.y)
                let tScreen = CGPoint(x: tNorm.x * canvasSize.width, y: tNorm.y * canvasSize.height)
                var lead = Path()
                lead.move(to: pScreen)
                lead.addLine(to: tScreen)
                ctx.stroke(lead, with: .color(.white.opacity(0.92)), style: StrokeStyle(lineWidth: 5.5, lineCap: .round, dash: [6, 5]))
                ctx.stroke(lead, with: .color(EnigmaTheme.player), style: StrokeStyle(lineWidth: 2.8, lineCap: .round, dash: [6, 5]))
            }
        }

        for route in routes {
            let pts: [(CGPoint, Bool)] = route.stops.map { stop in
                let norm = transform.projectToNormalized(refX: stop.point.x, refY: stop.point.y)
                let screen = CGPoint(x: norm.x * canvasSize.width, y: norm.y * canvasSize.height)
                let cleared = state.clearedPointIDs.contains(stop.point.id)
                return (screen, cleared)
            }
            guard pts.count >= 2 else { continue }

            for i in 0..<(pts.count - 1) {
                let (a, clearedA) = pts[i]
                let (b, clearedB) = pts[i + 1]
                let legCleared = clearedA && clearedB

                var seg = Path()
                seg.move(to: a)
                seg.addLine(to: b)

                let alpha = legCleared ? 0.26 : 0.94
                ctx.stroke(
                    seg,
                    with: .color(.white.opacity(0.92 * alpha)),
                    style: StrokeStyle(lineWidth: 6.0, lineCap: .round, lineJoin: .round)
                )
                ctx.stroke(
                    seg,
                    with: .color(routeColor.opacity(alpha)),
                    style: StrokeStyle(
                        lineWidth: 3.0,
                        lineCap: .round,
                        lineJoin: .round,
                        dash: legCleared ? [4, 6] : []
                    )
                )

                let segLen = hypot(b.x - a.x, b.y - a.y)
                if segLen > 46 && !legCleared {
                    let mid = CGPoint(x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5)
                    let angle = atan2(b.y - a.y, b.x - a.x)
                    drawChevron(ctx: &ctx, at: mid, angle: angle, color: routeColor)
                }
            }
        }
    }

    private func drawChevron(ctx: inout GraphicsContext, at p: CGPoint, angle: Double, color: Color) {
        let size: CGFloat = 6.0
        let back1 = angle + .pi - 0.58
        let back2 = angle + .pi + 0.58
        var arrow = Path()
        arrow.move(to: CGPoint(x: p.x + cos(back1) * size, y: p.y + sin(back1) * size))
        arrow.addLine(to: p)
        arrow.addLine(to: CGPoint(x: p.x + cos(back2) * size, y: p.y + sin(back2) * size))
        ctx.stroke(arrow, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: 4.2, lineCap: .round, lineJoin: .round))
        ctx.stroke(arrow, with: .color(color), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
    }

    private func drawPins(ctx: inout GraphicsContext, placed: [PlacedPin], clipRect: CGRect) {
        var occupiedRects: [CGRect] = placed.map { pin in
            let r: CGFloat = pin.isCleared ? 11 : (pin.stop.point.category.isBoss ? 17 : 14)
            return CGRect(x: pin.displayCenter.x - r, y: pin.displayCenter.y - r, width: r * 2, height: r * 2)
        }

        for pin in placed {
            let pt = pin.stop.point
            let center = pin.displayCenter
            let isCleared = pin.isCleared
            let isNext = pin.isNext
            let isBoss = pt.category.isBoss
            let half: CGFloat = isCleared ? 9.5 : (isBoss ? 14.5 : 11.5)
            let alpha: Double = isCleared ? 0.42 : 0.98

            // Subtle white-cased leader stem when a pin was nudged away from a stacked neighbor or UI prompt
            let offsetDist = hypot(center.x - pin.trueCenter.x, center.y - pin.trueCenter.y)
            if offsetDist > 4 {
                var stem = Path()
                stem.move(to: pin.trueCenter)
                stem.addLine(to: center)
                ctx.stroke(stem, with: .color(.white.opacity(0.88)), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
                ctx.stroke(stem, with: .color(pt.category.themeColor.opacity(0.85)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                ctx.fill(Path(ellipseIn: CGRect(x: pin.trueCenter.x - 3, y: pin.trueCenter.y - 3, width: 6, height: 6)), with: .color(.white))
            }

            // Focus ring around the very next uncleared stop
            if isNext {
                let ringRadius = half + 5.5
                let ringPath = isBoss
                    ? roundedDiamondPath(center: center, radius: ringRadius, cornerRadius: 5.5)
                    : Path(ellipseIn: CGRect(x: center.x - ringRadius, y: center.y - ringRadius, width: ringRadius * 2, height: ringRadius * 2))
                ctx.stroke(ringPath, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: 4.2))
                ctx.stroke(ringPath, with: .color(pt.category.themeColor), style: StrokeStyle(lineWidth: 2.2))
            }

            // Geometry-coded shape: rounded-diamond for Bosses, circle for Elites
            let shapePath: Path = isBoss
                ? roundedDiamondPath(center: center, radius: half * 1.08, cornerRadius: 4.5)
                : Path(ellipseIn: CGRect(x: center.x - half, y: center.y - half, width: half * 2, height: half * 2))

            ctx.drawLayer { layerCtx in
                layerCtx.addFilter(.shadow(color: .black.opacity(0.28 * alpha), radius: 3.5, x: 0, y: 2))
                let fillColor = isCleared ? EnigmaTheme.cleared : pt.category.themeColor
                layerCtx.fill(shapePath, with: .color(fillColor.opacity(alpha)))
            }

            // Conditional RNG spawns wear a dashed collar so state reads by geometry alone
            let collarStyle: StrokeStyle = pt.conditional
                ? StrokeStyle(lineWidth: 2.3, dash: [4, 2.5])
                : StrokeStyle(lineWidth: 2.3)
            ctx.stroke(shapePath, with: .color(.white.opacity(alpha)), style: collarStyle)

            // SF Symbol checkmark when cleared, otherwise upright SF Pro Rounded order number
            if isCleared {
                let checkResolved = ctx.resolve(
                    Text(Image(systemName: "checkmark"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(.white)
                )
                ctx.draw(checkResolved, at: center, anchor: .center)
            } else {
                let numResolved = ctx.resolve(
                    Text("\(pin.stop.order)")
                        .font(.system(size: isBoss ? 12 : 10.5, weight: .bold, design: .rounded))
                        .foregroundColor(pt.category.pinForegroundColor)
                )
                ctx.draw(numResolved, at: center, anchor: .center)
            }

            // Non-redundant metadata pill (>= 11pt floor) with collision avoidance
            if !isCleared && state.showBadges, let pillText = nonRedundantTag(for: pt) {
                let textResolved = ctx.resolve(
                    Text(pillText)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(Color(red: 0.08, green: 0.09, blue: 0.11))
                )
                let textSize = textResolved.measure(in: CGSize(width: 140, height: 22))
                let pillW = textSize.width + 10
                let pillH = textSize.height + 3

                // Try below, above, right, left until non-overlapping with existing pills
                let candidates: [CGRect] = [
                    CGRect(x: center.x - pillW / 2, y: center.y + half + 5, width: pillW, height: pillH),
                    CGRect(x: center.x - pillW / 2, y: center.y - half - pillH - 5, width: pillW, height: pillH),
                    CGRect(x: center.x + half + 6, y: center.y - pillH / 2, width: pillW, height: pillH),
                    CGRect(x: center.x - half - pillW - 6, y: center.y - pillH / 2, width: pillW, height: pillH)
                ]
                let chosen = candidates.first { rect in
                    clipRect.contains(rect) && !occupiedRects.contains(where: { $0.intersects(rect.insetBy(dx: -2, dy: -2)) })
                } ?? candidates[0]
                occupiedRects.append(chosen)

                let pillPath = Path(roundedRect: chosen, cornerRadius: 5.5, style: .continuous)
                ctx.drawLayer { layerCtx in
                    layerCtx.addFilter(.shadow(color: .black.opacity(0.18), radius: 2.5, x: 0, y: 1))
                    layerCtx.fill(pillPath, with: .color(.white.opacity(0.94)))
                }
                ctx.stroke(pillPath, with: .color(pt.category.themeColor.opacity(0.6)), lineWidth: 1)
                ctx.draw(textResolved, at: CGPoint(x: chosen.midX, y: chosen.midY), anchor: .center)
            }
        }
    }

    private func roundedDiamondPath(center: CGPoint, radius: CGFloat, cornerRadius: CGFloat) -> Path {
        let side = radius * 1.42
        let baseRect = CGRect(x: -side / 2, y: -side / 2, width: side, height: side)
        let rounded = Path(roundedRect: baseRect, cornerRadius: cornerRadius, style: .continuous)
        let t = CGAffineTransform(translationX: center.x, y: center.y)
            .rotated(by: .pi / 4)
        return rounded.applying(t)
    }

    /// Zero duplicate labels: shape + color already identify Boss vs Elite, so pills carry only extra distinctions.
    private func nonRedundantTag(for point: EnemyPoint) -> String? {
        var parts: [String] = []
        if point.category == .bossCacophony || point.category == .eliteCacophony {
            parts.append("Cacophony")
        } else if point.category == .bossSpecial {
            parts.append("Special")
        }
        if let tag = point.compactTag {
            parts.append(tag)
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func lockStatusPill(transform: MapTransform) -> some View {
        // ZZZ's map background is light gray; in Dark Mode, tint the glass darkly so white numerals clear >= 7:1 contrast.
        let pillTint: Color? = colorScheme == .dark ? Color.black.opacity(0.56) : nil

        return HStack(spacing: 8) {
            Circle()
                .fill(transform.confidence >= 0.55 ? EnigmaTheme.cleared : EnigmaTheme.player)
                .frame(width: 8, height: 8)

            Text(transform.mapSlug.displayName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)

            Divider()
                .frame(height: 12)

            // Disjoint counts matching the HUD capsules (Bosses + Cacophony + Elites = total)
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    Image(systemName: EnemyCategory.boss.symbolName)
                        .foregroundStyle(EnemyCategory.boss.themeColor)
                    Text("\(state.visibleStandardBossCount)")
                        .foregroundStyle(.primary)
                }
                if state.visibleCacophonyCount > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: EnemyCategory.bossCacophony.symbolName)
                            .foregroundStyle(EnemyCategory.bossCacophony.themeColor)
                        Text("\(state.visibleCacophonyCount)")
                            .foregroundStyle(.primary)
                    }
                }
                HStack(spacing: 3) {
                    Image(systemName: EnemyCategory.elite.symbolName)
                        .foregroundStyle(EnemyCategory.elite.themeColor)
                    Text("\(state.visibleStandardEliteCount)")
                        .foregroundStyle(.primary)
                }
            }
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .monospacedDigit()

            Text(String(format: "%.0f%%", transform.confidence * 100))
                .font(.system(size: 11.5, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 7)
        .background {
            if colorScheme == .dark {
                Capsule().fill(Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.68))
            }
        }
        .nativeGlass(tint: pillTint, in: Capsule())
    }
}
