import SwiftUI

enum AppTheme {
    static let bgDark = Color(red: 0.06, green: 0.07, blue: 0.11)
    static let cardBg = Color(red: 0.11, green: 0.13, blue: 0.19)
    static let cardElevated = Color(red: 0.15, green: 0.18, blue: 0.26)
    static let gold = Color(red: 1.0, green: 0.78, blue: 0.20)
    static let cyan = Color(red: 0.25, green: 0.85, blue: 1.0)
    static let emerald = Color(red: 0.22, green: 0.86, blue: 0.52)
    static let crimson = Color(red: 0.96, green: 0.28, blue: 0.36)
    static let purple = Color(red: 0.72, green: 0.38, blue: 1.0)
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

struct GameButtonStyle: ButtonStyle {
    var gradient: [Color] = [Color(red: 1.0, green: 0.74, blue: 0.18), Color(red: 0.92, green: 0.48, blue: 0.08)]
    var cornerRadius: CGFloat = 14

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .heavy, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(
                LinearGradient(colors: gradient, startPoint: .top, endPoint: .bottom)
            )
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.32), lineWidth: 1.2)
            )
            .shadow(color: gradient.last?.opacity(0.45) ?? .clear, radius: 6, y: 3)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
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
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(AppTheme.gold)
                    .cornerRadius(4)
            }
            Text(rarity.displayName)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(rarity.color.opacity(0.85))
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
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(title)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.gold)

                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 12)], spacing: 12) {
                        ForEach(rewards) { item in
                            VStack(spacing: 6) {
                                ZStack(alignment: .topTrailing) {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(item.rarity.color.opacity(0.22))
                                        .frame(width: 64, height: 64)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(item.rarity.color, lineWidth: 2)
                                        )
                                    Image(systemName: item.iconName)
                                        .font(.system(size: 26, weight: .bold))
                                        .foregroundColor(item.rarity.color)
                                        .frame(width: 64, height: 64)
                                    if item.isSTier {
                                        Text("S")
                                            .font(.system(size: 10, weight: .black))
                                            .foregroundColor(.black)
                                            .padding(.horizontal, 4)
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
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(item.rarity.color)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity)
                            .background(AppTheme.cardBg)
                            .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .frame(maxHeight: 380)

                Button("收下奖励") {
                    onDismiss()
                }
                .buttonStyle(GameButtonStyle())
            }
            .padding(20)
            .background(AppTheme.cardElevated)
            .cornerRadius(22)
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(AppTheme.gold.opacity(0.55), lineWidth: 1.5))
            .padding(20)
        }
    }
}
