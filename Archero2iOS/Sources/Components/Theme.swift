import SwiftUI

enum AppTheme {
    static let bgDark = Color(red: 0.05, green: 0.06, blue: 0.10)
    static let bgMid = Color(red: 0.09, green: 0.11, blue: 0.18)
    static let cardBg = Color(red: 0.11, green: 0.13, blue: 0.21)
    static let cardBgBottom = Color(red: 0.08, green: 0.10, blue: 0.16)
    static let cardElevated = Color(red: 0.15, green: 0.18, blue: 0.28)
    static let gold = Color(red: 1.0, green: 0.79, blue: 0.22)
    static let goldDeep = Color(red: 0.90, green: 0.48, blue: 0.08)
    static let cyan = Color(red: 0.24, green: 0.86, blue: 1.0)
    static let emerald = Color(red: 0.20, green: 0.86, blue: 0.54)
    static let crimson = Color(red: 0.98, green: 0.28, blue: 0.38)
    static let purple = Color(red: 0.72, green: 0.40, blue: 1.0)

    /// Rich layered fantasy-RPG canvas backdrop with subtle upper ambient glow.
    static var screenBackground: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.09, green: 0.11, blue: 0.19), bgDark, Color(red: 0.04, green: 0.05, blue: 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [Color(red: 0.30, green: 0.22, blue: 0.55).opacity(0.26), .clear],
                center: .topLeading,
                startRadius: 20,
                endRadius: 340
            )
            RadialGradient(
                colors: [gold.opacity(0.12), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 260
            )
        }
        .ignoresSafeArea()
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgb: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgb)
        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

/// Beveled 3D RPG obsidian panel with top specular highlight and optional accent trim.
struct GamePanelModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var accent: Color = .white.opacity(0.16)
    var lineWidth: CGFloat = 1.1

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.cardBg, AppTheme.cardBgBottom],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    // Subtle top specular sheen
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.08), .clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [accent.opacity(0.85), accent.opacity(0.28)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: lineWidth
                    )
            )
            .shadow(color: Color.black.opacity(0.36), radius: 8, y: 4)
    }
}

extension View {
    func gamePanel(cornerRadius: CGFloat = 16, accent: Color = .white.opacity(0.16), lineWidth: CGFloat = 1.1) -> some View {
        modifier(GamePanelModifier(cornerRadius: cornerRadius, accent: accent, lineWidth: lineWidth))
    }
}

struct GameButtonStyle: ButtonStyle {
    var gradient: [Color] = [Color(red: 1.0, green: 0.78, blue: 0.22), Color(red: 0.90, green: 0.45, blue: 0.06)]
    var cornerRadius: CGFloat = 14

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .black, design: .rounded))
            .foregroundColor(.white)
            .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                ZStack {
                    // Bottom bevel lip for tactile arcade button depth
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill((gradient.last ?? AppTheme.goldDeep).opacity(0.85))
                        .offset(y: configuration.isPressed ? 0 : 3)

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(LinearGradient(colors: gradient, startPoint: .top, endPoint: .bottom))

                    // Upper specular gloss strip
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.34), Color.white.opacity(0.05), .clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                        .padding(1.5)
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.42), lineWidth: 1.1)
            )
            .shadow(color: (gradient.last ?? .orange).opacity(configuration.isPressed ? 0.2 : 0.48), radius: 8, y: 4)
            .offset(y: configuration.isPressed ? 2 : 0)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.11), value: configuration.isPressed)
    }
}

struct RarityBadgeView: View {
    let rarity: ItemRarity
    var isSTier: Bool = false

    var body: some View {
        HStack(spacing: 3) {
            if isSTier {
                Text("S")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1)
                    .background(
                        LinearGradient(colors: [Color(red: 1.0, green: 0.90, blue: 0.35), AppTheme.goldDeep], startPoint: .top, endPoint: .bottom)
                    )
                    .cornerRadius(4)
            }
            Text(rarity.displayName)
                .font(.system(size: 10, weight: .heavy))
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(rarity.color.opacity(0.9))
                .cornerRadius(5)
        }
    }
}

struct GachaRewardSheet: View {
    let title: String
    let rewards: [GachaRewardItem]
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.84).ignoresSafeArea()
            RadialGradient(
                colors: [AppTheme.gold.opacity(0.24), .clear],
                center: .center,
                startRadius: 20,
                endRadius: 280
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundColor(AppTheme.gold)
                    Text(title)
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(AppTheme.gold)
                    Image(systemName: "sparkles")
                        .foregroundColor(AppTheme.gold)
                }

                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 12)], spacing: 12) {
                        ForEach(rewards) { item in
                            VStack(spacing: 6) {
                                ZStack(alignment: .topTrailing) {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [item.rarity.color.opacity(0.32), item.rarity.color.opacity(0.10)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .frame(width: 66, height: 66)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                .stroke(item.rarity.color, lineWidth: 2)
                                        )
                                        .shadow(color: item.rarity.color.opacity(0.42), radius: 6, y: 2)
                                    Image(systemName: item.iconName)
                                        .font(.system(size: 26, weight: .bold))
                                        .foregroundColor(item.rarity.color)
                                        .frame(width: 66, height: 66)
                                    if item.isSTier {
                                        Text("S")
                                            .font(.system(size: 10, weight: .black))
                                            .foregroundColor(.black)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1)
                                            .background(AppTheme.gold)
                                            .cornerRadius(4)
                                            .offset(x: 4, y: -4)
                                    }
                                }
                                Text(item.title)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                                Text(item.rarity.displayName)
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundColor(item.rarity.color)
                            }
                            .padding(9)
                            .frame(maxWidth: .infinity)
                            .gamePanel(cornerRadius: 13, accent: item.rarity.color.opacity(0.45))
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .frame(maxHeight: 380)

                Button("收下战利品") {
                    onDismiss()
                }
                .buttonStyle(GameButtonStyle())
            }
            .padding(20)
            .gamePanel(cornerRadius: 24, accent: AppTheme.gold.opacity(0.70), lineWidth: 1.5)
            .padding(20)
        }
    }
}
