import AppKit
import SwiftUI
import ZZZEnigmaCore

/// Semantic system palette and native macOS 26+ Liquid Glass primitives
/// with automatic native material fallback on macOS 14–15 and Reduced Transparency support.
enum EnigmaTheme {
    static let routeAccent = Color.accentColor
    static let cleared = Color(nsColor: .systemGreen)
    static let player = Color(nsColor: .systemOrange)
    static let destructive = Color(nsColor: .systemRed)
    static let hairline = Color(nsColor: .separatorColor)

    /// Distinct architectural floor hues for Darkwater zones (intentionally separate from Boss crimson & Elite amber).
    static func floorZoneColor(index: Int) -> Color {
        switch index {
        case 0: return Color(nsColor: .systemBlue)
        case 1: return Color(nsColor: .systemTeal)
        default: return Color(nsColor: .systemIndigo)
        }
    }
}

extension EnemyCategory {
    var themeColor: Color {
        switch self {
        case .boss:
            return Color(nsColor: .systemRed)
        case .bossCacophony:
            return Color(nsColor: .systemCyan)
        case .bossSpecial:
            return Color(red: 0.36, green: 0.42, blue: 0.51) // Crisp silver-slate, >= 5.5:1 contrast with white ink
        case .elite:
            return Color(nsColor: .systemOrange)
        case .eliteCacophony:
            return Color(nsColor: .systemTeal)
        }
    }

    var pinForegroundColor: Color {
        .white
    }

    var pillLabel: String {
        switch self {
        case .boss: return "Boss"
        case .bossCacophony: return "C-Boss"
        case .bossSpecial: return "Special"
        case .elite: return "Elite"
        case .eliteCacophony: return "C-Elite"
        }
    }

    var symbolName: String {
        switch self {
        case .boss:
            return "crown.fill"
        case .bossCacophony:
            return "bolt.fill"
        case .bossSpecial:
            return "star.fill"
        case .elite:
            return "flame.fill"
        case .eliteCacophony:
            return "wind"
        }
    }
}

/// Groups neighboring Liquid Glass surfaces on macOS 26+ so their edges merge natively.
struct NativeGlassContainer<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    init(spacing: CGFloat = 10, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }
}

private struct NativeGlassModifier<S: InsettableShape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let tint: Color?
    let clear: Bool
    let interactive: Bool
    let shape: S

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background {
                    shape
                        .fill(Color(nsColor: .windowBackgroundColor))
                        .overlay {
                            if let tint {
                                shape.fill(tint.opacity(0.16))
                            }
                        }
                }
                .overlay {
                    shape.strokeBorder(Color(nsColor: .separatorColor), lineWidth: 1)
                }
                .clipShape(shape)
        } else if #available(macOS 26.0, *) {
            let base: Glass = clear ? .clear : .regular
            let tinted: Glass = tint.map { base.tint($0) } ?? base
            let finalGlass: Glass = interactive ? tinted.interactive() : tinted
            content.glassEffect(finalGlass, in: shape)
        } else {
            content
                .background {
                    shape
                        .fill(clear ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(.regularMaterial))
                        .overlay {
                            if let tint {
                                shape.fill(tint.opacity(0.24))
                            }
                        }
                }
                .overlay {
                    shape.strokeBorder(Color(nsColor: .separatorColor).opacity(0.55), lineWidth: 0.75)
                }
                .clipShape(shape)
        }
    }
}

extension View {
    /// Applies real macOS 26+ Liquid Glass (`.glassEffect`) with native material fallback on macOS 14–15
    /// and an opaque fallback when Reduce Transparency is active.
    func nativeGlass<S: InsettableShape>(
        tint: Color? = nil,
        clear: Bool = false,
        interactive: Bool = false,
        in shape: S
    ) -> some View {
        modifier(NativeGlassModifier(tint: tint, clear: clear, interactive: interactive, shape: shape))
    }

    /// Applies `.buttonStyle(.glass)` / `.buttonStyle(.glassProminent)` on macOS 26+ and native bordered styles on macOS 14–15.
    @ViewBuilder
    func nativeGlassButton(prominent: Bool = false) -> some View {
        if #available(macOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            if prominent {
                self.buttonStyle(.borderedProminent)
            } else {
                self.buttonStyle(.bordered)
            }
        }
    }
}
