import SwiftUI

struct EquipmentView: View {
    @EnvironmentObject var store: GameStore
    @State private var selectedSlot: GearSlot = .weapon
    @State private var inspectingItem: EquipmentItem? = nil

    var body: some View {
        let stats = store.computePlayerStats()

        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Combat Power & Equipped 6-Slot Paperdoll
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("总战力 \(stats.combatPower)")
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundColor(AppTheme.gold)
                            Text("共享部位等级 · 切换装备零损继承强化等级")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.68))
                        }
                        Spacer()
                        Button("一键合成") {
                            _ = store.quickFuseAllLowRarity()
                        }
                        .buttonStyle(GameButtonStyle(gradient: [AppTheme.purple, Color.indigo], cornerRadius: 10))
                    }

                    // 6-Slot Grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(GearSlot.allCases) { slot in
                            slotCard(slot)
                        }
                    }

                    // Selected Slot Shared Level Upgrade Panel
                    slotUpgradePanel(selectedSlot)
                }
                .padding(14)
                .gamePanel(cornerRadius: 18, accent: AppTheme.gold.opacity(0.42), lineWidth: 1.2)

                // Inventory Bag
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("装备背包 (\(store.save.equipmentInventory.count))")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Spacer()
                        Text("点击装备可穿戴 / 铁匠铺升阶合成")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.6))
                    }

                    let sortedBag = store.save.equipmentInventory.sorted { lhs, rhs in
                        if lhs.rarity != rhs.rarity { return lhs.rarity > rhs.rarity }
                        if lhs.isSTier != rhs.isSTier { return lhs.isSTier && !rhs.isSTier }
                        return lhs.template.slot.rawValue < rhs.template.slot.rawValue
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 10)], spacing: 10) {
                        ForEach(sortedBag) { item in
                            inventoryTile(item)
                        }
                    }
                }
                .padding(14)
                .gamePanel(cornerRadius: 18, accent: .white.opacity(0.18))
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 22)
        }
        .sheet(item: $inspectingItem) { item in
            itemDetailSheet(item)
        }
    }

    private func slotCard(_ slot: GearSlot) -> some View {
        let eq = store.equippedItem(for: slot)
        let lvl = store.slotLevel(for: slot)
        let isSelected = selectedSlot == slot
        let borderColor = isSelected ? AppTheme.gold : (eq?.rarity.color ?? Color.white.opacity(0.2))

        return Button {
            selectedSlot = slot
            SoundManager.shared.play(.buttonTap)
        } label: {
            VStack(spacing: 5) {
                HStack {
                    Text("Lv.\(lvl)")
                        .font(.system(size: 10, weight: .black))
                        .foregroundColor(AppTheme.gold)
                    Spacer()
                    if eq?.isSTier == true {
                        Text("S")
                            .font(.system(size: 9, weight: .black))
                            .foregroundColor(.black)
                            .padding(.horizontal, 4)
                            .background(AppTheme.gold)
                            .cornerRadius(3)
                    }
                }
                Image(systemName: slot.iconName)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(eq?.rarity.color ?? .white.opacity(0.4))
                Text(eq?.template.name ?? slot.displayName)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                if let eq = eq {
                    Text(slot.isAttackSlot ? "攻 +\(Int(eq.statValue(slotLevel: lvl)))" : "血 +\(Int(eq.statValue(slotLevel: lvl)))")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(eq.rarity.color)
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(AppTheme.cardElevated)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(borderColor, lineWidth: isSelected ? 2.2 : 1.2))
        }
    }

    private func slotUpgradePanel(_ slot: GearSlot) -> some View {
        let lvl = store.slotLevel(for: slot)
        let scrolls = store.slotScrolls(for: slot)
        let cost = store.upgradeSlotCost(for: slot)

        return HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("强化【\(slot.displayName)部位】Lv.\(lvl) → Lv.\(lvl + 1)")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(.white)
                Text("消耗 \(cost.gold) 金币 · \(cost.scrolls) \(slot.displayName)卷轴 (持有 \(scrolls))")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.72))
            }
            Spacer()
            Button("升级部位") {
                store.upgradeSlot(slot)
            }
            .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color.teal], cornerRadius: 10))
        }
        .padding(10)
        .background(AppTheme.bgDark.opacity(0.65))
        .cornerRadius(12)
    }

    private func inventoryTile(_ item: EquipmentItem) -> some View {
        let isEquipped = store.save.equippedGearIds[item.template.slot.rawValue] == item.id
        let fusable = store.canFuse(item: item)

        return Button {
            inspectingItem = item
        } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(item.rarity.color.opacity(0.20))
                        .frame(width: 56, height: 56)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(item.rarity.color, lineWidth: 1.8))
                    Image(systemName: item.template.slot.iconName)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(item.rarity.color)
                        .frame(width: 56, height: 56)
                    if item.isSTier {
                        Text("S")
                            .font(.system(size: 9, weight: .black))
                            .foregroundColor(.black)
                            .padding(.horizontal, 4)
                            .background(AppTheme.gold)
                            .cornerRadius(3)
                            .offset(x: 3, y: -3)
                    } else if fusable {
                        Circle()
                            .fill(AppTheme.emerald)
                            .frame(width: 10, height: 10)
                            .offset(x: 3, y: -3)
                    }
                }
                Text(item.template.name)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(isEquipped ? "已穿戴" : item.rarity.displayName)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(isEquipped ? AppTheme.emerald : item.rarity.color)
            }
            .padding(6)
            .frame(maxWidth: .infinity)
            .background(AppTheme.cardElevated)
            .cornerRadius(12)
        }
    }

    private func itemDetailSheet(_ item: EquipmentItem) -> some View {
        let latest = store.save.equipmentInventory.first(where: { $0.id == item.id }) ?? item
        let lvl = store.slotLevel(for: latest.template.slot)
        let isEquipped = store.save.equippedGearIds[latest.template.slot.rawValue] == latest.id
        let canFuse = store.canFuse(item: latest)
        let matCount = store.fusionMaterials(for: latest).count
        let needed = store.requiredFodderCount(for: latest.rarity)

        return NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    RarityBadgeView(rarity: latest.rarity, isSTier: latest.isSTier)
                    Text(latest.template.name)
                        .font(.system(size: 22, weight: .black, design: .rounded))
                    Text("\(latest.template.setType.displayName)套装 · \(latest.template.setType.buildSummary)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(latest.template.setType.accentColor)
                    Text("\(latest.template.slot.isAttackSlot ? "攻击力" : "最大生命") +\(Int(latest.statValue(slotLevel: lvl))) (部位 Lv.\(lvl))")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundColor(.primary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("品阶被动技能")
                        .font(.system(size: 14, weight: .bold))
                    passiveRow(tier: "史诗", text: latest.template.epicPassive, unlocked: latest.rarity >= .epic)
                    passiveRow(tier: "传说", text: latest.template.legendaryPassive, unlocked: latest.rarity >= .legendary)
                    if let mythic = latest.template.mythicPassive {
                        passiveRow(tier: "神话", text: mythic, unlocked: latest.rarity >= .mythic)
                    } else {
                        Text("提示：普通装备最高升阶至【传说+3】，仅 S 级装备可进阶【神话 / 混沌】。")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(14)

                HStack(spacing: 12) {
                    if !isEquipped {
                        Button("穿戴装备") {
                            store.equip(latest)
                            inspectingItem = nil
                        }
                        .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color.teal]))
                    }

                    if let next = latest.rarity.nextRarity, latest.rarity < latest.rarity.maxAllowedRarity(isSTier: latest.isSTier) {
                        Button("铁匠合成 → \(next.displayName) (\(matCount)/\(needed))") {
                            if store.fuseItem(latest) {
                                inspectingItem = store.save.equipmentInventory.first(where: { $0.id == latest.id })
                            }
                        }
                        .buttonStyle(GameButtonStyle(gradient: canFuse ? [AppTheme.gold, Color.orange] : [Color.gray, Color.gray.opacity(0.8)]))
                        .disabled(!canFuse)
                    }
                }
                Spacer()
            }
            .padding(20)
            .navigationTitle("装备详情与锻造")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { inspectingItem = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func passiveRow(tier: String, text: String, unlocked: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(tier)
                .font(.system(size: 10, weight: .black))
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(unlocked ? AppTheme.purple : Color.gray)
                .cornerRadius(4)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(unlocked ? .primary : .secondary)
        }
    }
}
