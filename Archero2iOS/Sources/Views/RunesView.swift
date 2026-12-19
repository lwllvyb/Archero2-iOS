import SwiftUI

struct RunesView: View {
    @EnvironmentObject var store: GameStore
    let onOpenRuneRuins: () -> Void
    @State private var inspectingRune: RuneItem? = nil
    @State private var filterCategory: RuneCategory? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Header Actions
                HStack(spacing: 10) {
                    Button("符文遗迹挖宝 (\(store.save.runeShovels))") {
                        onOpenRuneRuins()
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.purple, Color.indigo], cornerRadius: 12))

                    Button("一键合成符文") {
                        _ = store.quickFuseRunes()
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color.teal], cornerRadius: 12))
                }

                // Authentic Archero 2 Rune Board (4 Enhancement / 4 Ability / 2 Blessing / 3 Etched)
                VStack(alignment: .leading, spacing: 12) {
                    Text("符文星盘 · 局外构筑")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)

                    runeSlotRow(title: "增强符文 (左4孔)", ids: store.save.equippedEnhancementRuneIds, maxSlots: 4, accent: AppTheme.cyan)
                    runeSlotRow(title: "能力符文 (右4孔)", ids: store.save.equippedAbilityRuneIds, maxSlots: 4, accent: AppTheme.emerald)
                    runeSlotRow(title: "祝福符文 (中2孔)", ids: store.save.equippedBlessingRuneIds, maxSlots: 2, accent: AppTheme.gold)
                    runeSlotRow(
                        title: "铭刻符文 (已解锁 \(store.unlockedEtchedSlotCount)/3 孔)",
                        ids: store.save.equippedEtchedRuneIds,
                        maxSlots: 3,
                        unlockedCount: store.unlockedEtchedSlotCount,
                        accent: AppTheme.purple
                    )
                }
                .padding(14)
                .background(AppTheme.cardBg)
                .cornerRadius(18)

                // Rune Bag with Category Filter
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("符文背包 (\(store.save.runeInventory.count))")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundColor(.white)
                        Spacer()
                        Text("附魔石: \(store.save.enchantStones)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(AppTheme.purple)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            filterChip(title: "全部", category: nil)
                            ForEach(RuneCategory.allCases, id: \.self) { cat in
                                filterChip(title: cat.displayName, category: cat)
                            }
                        }
                    }

                    let items = store.save.runeInventory
                        .filter { filterCategory == nil || $0.template.category == filterCategory }
                        .sorted { lhs, rhs in
                            if lhs.rarity != rhs.rarity { return lhs.rarity > rhs.rarity }
                            return lhs.template.category.rawValue < rhs.template.category.rawValue
                        }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 10)], spacing: 10) {
                        ForEach(items) { rune in
                            runeTile(rune)
                        }
                    }
                }
                .padding(14)
                .background(AppTheme.cardBg)
                .cornerRadius(18)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 22)
        }
        .sheet(item: $inspectingRune) { rune in
            runeDetailSheet(rune)
        }
    }

    private func runeSlotRow(title: String, ids: [UUID], maxSlots: Int, unlockedCount: Int? = nil, accent: Color) -> some View {
        let unlocked = unlockedCount ?? maxSlots
        return VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(accent)
            HStack(spacing: 8) {
                ForEach(0..<maxSlots, id: \.self) { idx in
                    let isLocked = idx >= unlocked
                    let rune: RuneItem? = idx < ids.count ? store.save.runeInventory.first(where: { $0.id == ids[idx] }) : nil
                    Button {
                        if let r = rune { inspectingRune = r }
                    } label: {
                        VStack(spacing: 3) {
                            if isLocked {
                                Image(systemName: "lock.fill")
                                    .foregroundColor(.white.opacity(0.35))
                                Text("未解锁")
                                    .font(.system(size: 9))
                                    .foregroundColor(.white.opacity(0.35))
                            } else if let r = rune {
                                Image(systemName: r.template.iconName)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(r.rarity.color)
                                Text(r.template.name)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                            } else {
                                Image(systemName: "plus")
                                    .foregroundColor(.white.opacity(0.3))
                                Text("空位")
                                    .font(.system(size: 9))
                                    .foregroundColor(.white.opacity(0.4))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(AppTheme.cardElevated)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(rune?.rarity.color ?? accent.opacity(0.3), lineWidth: 1.4))
                    }
                    .disabled(rune == nil)
                }
            }
        }
    }

    private func filterChip(title: String, category: RuneCategory?) -> some View {
        let active = filterCategory == category
        return Button(title) {
            filterCategory = category
        }
        .font(.system(size: 11, weight: .bold))
        .foregroundColor(active ? .black : .white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(active ? AppTheme.gold : AppTheme.cardElevated)
        .cornerRadius(8)
    }

    private func runeTile(_ rune: RuneItem) -> some View {
        let equipped = store.isRuneEquipped(rune)
        return Button {
            inspectingRune = rune
        } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(rune.rarity.color.opacity(0.22))
                        .frame(width: 54, height: 54)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(rune.rarity.color, lineWidth: 1.8))
                    Image(systemName: rune.template.iconName)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(rune.rarity.color)
                        .frame(width: 54, height: 54)
                    if rune.enchantLevel > 0 {
                        Text("+\(rune.enchantLevel)")
                            .font(.system(size: 9, weight: .black))
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .background(AppTheme.purple)
                            .cornerRadius(4)
                    }
                }
                Text(rune.template.name)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(equipped ? "已镶嵌" : rune.rarity.displayName)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(equipped ? AppTheme.emerald : rune.rarity.color)
            }
            .padding(6)
            .frame(maxWidth: .infinity)
            .background(AppTheme.cardElevated)
            .cornerRadius(12)
        }
    }

    private func runeDetailSheet(_ rune: RuneItem) -> some View {
        let latest = store.save.runeInventory.first(where: { $0.id == rune.id }) ?? rune
        let equipped = store.isRuneEquipped(latest)
        let enchantCost = 2 + latest.enchantLevel * 2

        return NavigationStack {
            VStack(spacing: 16) {
                RarityBadgeView(rarity: latest.rarity)
                Text("\(latest.template.name)\(latest.enchantLevel > 0 ? " +\(latest.enchantLevel)" : "")")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                Text(latest.template.category.displayName)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppTheme.purple)

                HStack(spacing: 18) {
                    if latest.atkBonus > 0 {
                        Label("攻击 +\(Int(latest.atkBonus))", systemImage: "bolt.fill")
                            .foregroundColor(.orange)
                    }
                    if latest.hpBonus > 0 {
                        Label("生命 +\(Int(latest.hpBonus))", systemImage: "heart.fill")
                            .foregroundColor(.green)
                    }
                }
                .font(.system(size: 15, weight: .heavy))

                VStack(alignment: .leading, spacing: 8) {
                    Text("基础效果：\(latest.template.effectSummary)")
                        .font(.system(size: 13, weight: .semibold))
                    Text(latest.template.epicBonusDescription)
                        .font(.system(size: 12))
                        .foregroundColor(latest.rarity >= .epic ? .primary : .secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)

                HStack(spacing: 12) {
                    Button(equipped ? "卸下符文" : "镶嵌符文") {
                        store.toggleEquipRune(latest)
                        inspectingRune = nil
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color.teal]))

                    Button("附魔强化 (\(enchantCost)石)") {
                        store.enchantRune(latest)
                        inspectingRune = store.save.runeInventory.first(where: { $0.id == latest.id })
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.purple, Color.indigo]))
                }
                Spacer()
            }
            .padding(20)
            .navigationTitle("符文详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { inspectingRune = nil }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
