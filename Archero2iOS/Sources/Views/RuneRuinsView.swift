import SwiftUI

struct RuneRuinsView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) var dismiss

    @State private var revealedTiles: [Int: RuneItem] = [:]
    @State private var boardRound: Int = 1

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bgDark.ignoresSafeArea()
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        Text("符文遗迹 · 九宫格挖宝 (第 \(boardRound) 轮)")
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundColor(AppTheme.gold)
                        Text("消耗 1 把符文铲翻开石板，有几率挖出史诗/传说及铭刻符文")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.75))
                        Label("剩余符文铲：\(store.save.runeShovels)", systemImage: "hammer.fill")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundColor(AppTheme.purple)
                            .padding(.top, 4)
                    }

                    // Authentic 3x3 Nine-Grid Board
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(0..<9, id: \.self) { idx in
                            tileView(index: idx)
                        }
                    }
                    .padding(16)
                    .background(AppTheme.cardBg)
                    .cornerRadius(20)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.purple.opacity(0.55), lineWidth: 1.5))

                    HStack(spacing: 12) {
                        Button("重置九宫格") {
                            revealedTiles = [:]
                            boardRound += 1
                            SoundManager.shared.play(.buttonTap)
                        }
                        .buttonStyle(GameButtonStyle(gradient: [AppTheme.cyan, Color.blue]))

                        Button("一键翻开全部") {
                            for idx in 0..<9 where revealedTiles[idx] == nil {
                                if let r = store.digRuneTile() {
                                    revealedTiles[idx] = r
                                } else {
                                    break
                                }
                            }
                        }
                        .buttonStyle(GameButtonStyle(gradient: [AppTheme.purple, Color.indigo]))
                    }

                    Button("300 钻石购买 5 把符文铲") {
                        store.buyShovels(count: 5, gemCost: 300)
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppTheme.cyan)

                    Spacer()
                }
                .padding(16)
            }
            .navigationTitle("符文遗迹")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func tileView(index: Int) -> some View {
        let revealed = revealedTiles[index]
        return Button {
            guard revealed == nil else { return }
            if let rune = store.digRuneTile() {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
                    revealedTiles[index] = rune
                }
            }
        } label: {
            ZStack {
                if let r = revealed {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(r.rarity.color.opacity(0.24))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(r.rarity.color, lineWidth: 2))
                    VStack(spacing: 4) {
                        Image(systemName: r.template.iconName)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(r.rarity.color)
                        Text(r.template.name)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(r.rarity.displayName)
                            .font(.system(size: 10, weight: .black))
                            .foregroundColor(r.rarity.color)
                    }
                    .padding(6)
                } else {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(LinearGradient(colors: [AppTheme.cardElevated, Color(red: 0.12, green: 0.14, blue: 0.22)], startPoint: .top, endPoint: .bottom))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.18), lineWidth: 1.5))
                    VStack(spacing: 4) {
                        Image(systemName: "questionmark.diamond.fill")
                            .font(.system(size: 26))
                            .foregroundColor(AppTheme.gold.opacity(0.8))
                        Text("点击挖掘")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.65))
                    }
                }
            }
            .frame(height: 98)
        }
    }
}
