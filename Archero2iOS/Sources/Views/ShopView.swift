import SwiftUI

struct ShopView: View {
    @EnvironmentObject var store: GameStore
    @State private var pullResults: [GachaRewardItem]? = nil
    @State private var pullTitle: String = "宝箱开启结果"

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Mythstone Rate-Up S-Tier Chest (Signature Archero 2 Chest!)
                mythstoneChestCard

                // Chromatic Standard S-Tier Chest
                chestCard(
                    title: "炫彩宝箱",
                    subtitle: "包含全部普通与 S 级史诗装备",
                    pityText: "10抽保底史诗 (\(store.save.gachaPity.chromaticEpicPity)/10) · 50抽保底S装 (\(store.save.gachaPity.chromaticSPity)/50)",
                    keyText: "炫彩钥匙：\(store.save.chromaticKeys)",
                    accent: AppTheme.purple,
                    singleCost: "1钥匙 / 300钻",
                    tenCost: "10连 / 2600钻",
                    onSingle: { triggerPull(title: "炫彩宝箱", type: .chromatic, count: 1) },
                    onTen: { triggerPull(title: "炫彩宝箱十连", type: .chromatic, count: 10) }
                )

                // Obsidian & Silver Chests
                chestCard(
                    title: "黑曜石宝箱",
                    subtitle: "精良 ~ 史诗普通套装",
                    pityText: "10抽保底史诗 (\(store.save.gachaPity.obsidianEpicPity)/10)",
                    keyText: "黑曜石钥匙：\(store.save.obsidianKeys)",
                    accent: AppTheme.cyan,
                    singleCost: "1钥匙 / 180钻",
                    tenCost: "5连 / 900钻",
                    onSingle: { triggerPull(title: "黑曜石宝箱", type: .obsidian, count: 1) },
                    onTen: { triggerPull(title: "黑曜石五连", type: .obsidian, count: 5) }
                )

                chestCard(
                    title: "白银宝箱",
                    subtitle: "日常狗粮与合成材料来源",
                    pityText: "普通 / 精良 / 稀有装备",
                    keyText: "白银钥匙：\(store.save.silverKeys)",
                    accent: Color.gray,
                    singleCost: "1钥匙 / 60钻",
                    tenCost: "5连 / 300钻",
                    onSingle: { triggerPull(title: "白银宝箱", type: .silver, count: 1) },
                    onTen: { triggerPull(title: "白银五连", type: .silver, count: 5) }
                )

                // Supplies & Sandbox Dev Pack
                VStack(alignment: .leading, spacing: 10) {
                    Text("补给商店")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundColor(.white)

                    HStack(spacing: 10) {
                        Button("购入 5 符文铲 (300钻)") {
                            store.buyShovels(count: 5, gemCost: 300)
                        }
                        .buttonStyle(GameButtonStyle(gradient: [AppTheme.purple, Color.indigo], cornerRadius: 11))

                        Button("恢复满体力 (免费)") {
                            store.refillEnergyFree()
                        }
                        .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color.teal], cornerRadius: 11))
                    }

                    Button {
                        store.grantSandboxDevPack()
                    } label: {
                        HStack {
                            Image(systemName: "wand.and.stars")
                            Text("领取测试体验大礼包（海量金钻 + S级神谕长枪）")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.gold, Color.orange], cornerRadius: 12))
                }
                .padding(14)
                .background(AppTheme.cardBg)
                .cornerRadius(16)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 22)
        }
        .overlay {
            if let items = pullResults {
                GachaRewardSheet(title: pullTitle, rewards: items) {
                    pullResults = nil
                }
            }
        }
    }

    private var mythstoneChestCard: some View {
        let featured = store.save.gachaPity.mythstoneFeaturedSet
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("星耀石 UP 宝箱")
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .foregroundColor(AppTheme.gold)
                        Text("定向 S 装")
                            .font(.system(size: 10, weight: .black))
                            .foregroundColor(.black)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.gold)
                            .cornerRadius(5)
                    }
                    Text("当前轮换 UP：【\(featured.displayName)套装】· \(featured.buildSummary)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(featured.accentColor)
                }
                Spacer()
                Button("切换UP套") {
                    store.rotateMythstoneSet()
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppTheme.cardElevated)
                .cornerRadius(8)
            }

            Text("10抽必出史诗 (\(store.save.gachaPity.mythstoneEpicPity)/10) · 50抽必出【\(featured.displayName) S装】(\(store.save.gachaPity.mythstoneSPity)/50)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(0.82))

            HStack(spacing: 10) {
                Button("单抽 (1钥匙/300钻)") {
                    triggerPull(title: "星耀石 UP 宝箱", type: .mythstone, count: 1)
                }
                .buttonStyle(GameButtonStyle(gradient: [featured.accentColor, Color.blue], cornerRadius: 11))

                Button("十连抽 (2600钻)") {
                    triggerPull(title: "星耀石 UP 十连", type: .mythstone, count: 10)
                }
                .buttonStyle(GameButtonStyle(gradient: [AppTheme.gold, Color.orange], cornerRadius: 11))
            }
        }
        .padding(14)
        .background(
            LinearGradient(colors: [featured.accentColor.opacity(0.22), AppTheme.cardBg], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .cornerRadius(18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.gold.opacity(0.65), lineWidth: 1.5))
    }

    private func chestCard(
        title: String,
        subtitle: String,
        pityText: String,
        keyText: String,
        accent: Color,
        singleCost: String,
        tenCost: String,
        onSingle: @escaping () -> Void,
        onTen: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.7))
                }
                Spacer()
                Text(keyText)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(accent)
            }
            Text(pityText)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.75))

            HStack(spacing: 10) {
                Button(singleCost, action: onSingle)
                    .buttonStyle(GameButtonStyle(gradient: [accent, accent.opacity(0.75)], cornerRadius: 10))
                Button(tenCost, action: onTen)
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.gold, Color.orange], cornerRadius: 10))
            }
        }
        .padding(14)
        .background(AppTheme.cardBg)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(accent.opacity(0.35), lineWidth: 1))
    }

    private func triggerPull(title: String, type: GameStore.ChestType, count: Int) {
        let res = store.openChest(type, count: count)
        if !res.isEmpty {
            pullTitle = title
            pullResults = res
        }
    }
}
