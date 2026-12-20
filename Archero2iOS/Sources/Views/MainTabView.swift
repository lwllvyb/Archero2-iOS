import SwiftUI

enum MainTab: Int, CaseIterable {
    case shop = 0
    case gear = 1
    case battle = 2
    case runes = 3
    case progression = 4

    var title: String {
        switch self {
        case .shop: return "商店"
        case .gear: return "装备"
        case .battle: return "战斗"
        case .runes: return "符文"
        case .progression: return "成长"
        }
    }

    var icon: String {
        switch self {
        case .shop: return "bag.fill"
        case .gear: return "shield.fill"
        case .battle: return "flame.fill"
        case .runes: return "sparkles"
        case .progression: return "crown.fill"
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var store: GameStore
    @State private var selectedTab: MainTab = .battle
    @State private var activeBattle: BattleLaunchConfig? = nil
    @State private var showRuneRuins = false
    @State private var showSettings = false

    var body: some View {
        ZStack {
            AppTheme.screenBackground

            VStack(spacing: 0) {
                topResourceBar

                Group {
                    switch selectedTab {
                    case .shop:
                        ShopView()
                    case .gear:
                        EquipmentView()
                    case .battle:
                        BattleHubView(
                            onLaunchBattle: { cfg in activeBattle = cfg },
                            onOpenRuneRuins: { showRuneRuins = true }
                        )
                    case .runes:
                        RunesView(onOpenRuneRuins: { showRuneRuins = true })
                    case .progression:
                        ProgressionView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomTabBar
            }

            // Toast Notification
            if let toast = store.toastMessage {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(AppTheme.gold)
                        Text(toast)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.90))
                            .overlay(Capsule().stroke(AppTheme.gold.opacity(0.8), lineWidth: 1.2))
                            .shadow(color: AppTheme.gold.opacity(0.28), radius: 10, y: 4)
                    )
                    .padding(.top, 56)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: store.toastMessage)
            }
        }
        .fullScreenCover(item: $activeBattle) { config in
            CombatContainerView(config: config) {
                activeBattle = nil
            }
            .environmentObject(store)
        }
        .sheet(isPresented: $showRuneRuins) {
            RuneRuinsView()
                .environmentObject(store)
        }
        .sheet(isPresented: $showSettings) {
            settingsSheet
        }
    }

    private var topResourceBar: some View {
        let expNeeded = max(1, store.save.playerLevel * 200)
        let expRatio = min(1.0, Double(store.save.playerExp) / Double(expNeeded))

        return HStack(spacing: 7) {
            // Player Level Crest with EXP Micro-Bar
            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [AppTheme.gold, AppTheme.goldDeep], startPoint: .top, endPoint: .bottom))
                        .frame(width: 22, height: 22)
                    Text("\(store.save.playerLevel)")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundColor(.black)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lv.\(store.save.playerLevel)")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.15)).frame(width: 30, height: 3.5)
                        Capsule().fill(AppTheme.gold).frame(width: 30 * expRatio, height: 3.5)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .gamePanel(cornerRadius: 12, accent: AppTheme.gold.opacity(0.45), lineWidth: 1)

            // Energy (tap to free refill)
            Button {
                store.refillEnergyFree()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(AppTheme.emerald)
                    Text("\(store.save.energy)/\(store.save.maxEnergy)")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(AppTheme.emerald.opacity(0.85))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 7)
                .gamePanel(cornerRadius: 12, accent: AppTheme.emerald.opacity(0.38), lineWidth: 1)
            }

            resourcePill(icon: "bitcoinsign.circle.fill", text: formatNumber(store.save.gold), color: AppTheme.gold)
            resourcePill(icon: "diamond.fill", text: formatNumber(store.save.gems), color: AppTheme.cyan)

            Spacer(minLength: 2)

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.9))
                    .frame(width: 33, height: 33)
                    .gamePanel(cornerRadius: 11, accent: .white.opacity(0.22), lineWidth: 1)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func resourcePill(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(color)
            Text(text)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .gamePanel(cornerRadius: 12, accent: color.opacity(0.32), lineWidth: 1)
    }

    private var bottomTabBar: some View {
        HStack(spacing: 6) {
            ForEach(MainTab.allCases, id: \.self) { tab in
                let isSelected = selectedTab == tab
                let isBattle = tab == .battle
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        selectedTab = tab
                    }
                    SoundManager.shared.play(.buttonTap)
                } label: {
                    VStack(spacing: 3) {
                        ZStack {
                            if isBattle {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: isSelected
                                                ? [AppTheme.gold, AppTheme.goldDeep]
                                                : [AppTheme.cardElevated, AppTheme.cardBg],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 36, height: 36)
                                    .overlay(Circle().stroke(isSelected ? Color.white.opacity(0.55) : AppTheme.gold.opacity(0.35), lineWidth: 1.2))
                                    .shadow(color: isSelected ? AppTheme.gold.opacity(0.55) : .clear, radius: 8, y: 2)
                            }
                            Image(systemName: tab.icon)
                                .font(.system(size: isBattle ? 18 : (isSelected ? 19 : 16), weight: .bold))
                                .foregroundColor(
                                    isBattle
                                        ? (isSelected ? .black : AppTheme.gold)
                                        : (isSelected ? AppTheme.gold : .white.opacity(0.55))
                                )
                        }
                        Text(tab.title)
                            .font(.system(size: 10, weight: isSelected ? .black : .semibold, design: .rounded))
                            .foregroundColor(isSelected ? AppTheme.gold : .white.opacity(0.55))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isSelected && !isBattle ? AppTheme.gold.opacity(0.15) : Color.clear)
                    )
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .gamePanel(cornerRadius: 22, accent: AppTheme.gold.opacity(0.28), lineWidth: 1.1)
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }

    private var settingsSheet: some View {
        NavigationStack {
            Form {
                Section("音频与触感") {
                    Toggle("战斗音效", isOn: $store.save.soundEnabled)
                        .onChange(of: store.save.soundEnabled) { _, _ in
                            store.syncAudioSettings()
                            store.persist()
                        }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("音效音量")
                            Spacer()
                            Text("\(Int(store.save.sfxVolume * 100))%")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $store.save.sfxVolume, in: 0...1, step: 0.05)
                            .onChange(of: store.save.sfxVolume) { _, _ in
                                store.syncAudioSettings()
                                store.persist()
                            }
                    }
                    .disabled(!store.save.soundEnabled)
                    Toggle("触觉震动反馈", isOn: $store.save.hapticsEnabled)
                        .onChange(of: store.save.hapticsEnabled) { _, _ in
                            store.syncAudioSettings()
                            store.persist()
                        }
                    Toggle("显示飘字伤害数值", isOn: $store.save.damageNumbersEnabled)
                        .onChange(of: store.save.damageNumbersEnabled) { _, _ in
                            store.persist()
                        }
                }

                Section("打击感与无障碍辅助") {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("屏幕震动强度")
                            Spacer()
                            Text("\(Int(store.save.shakeStrength * 100))%")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $store.save.shakeStrength, in: 0...1, step: 0.05)
                            .onChange(of: store.save.shakeStrength) { _, _ in
                                store.persist()
                            }
                    }
                    Toggle("减少强闪烁（光敏保护）", isOn: $store.save.reduceFlashing)
                        .onChange(of: store.save.reduceFlashing) { _, _ in
                            store.persist()
                        }
                    Toggle("减少镜头晃动与缩放", isOn: $store.save.reduceCameraMotion)
                        .onChange(of: store.save.reduceCameraMotion) { _, _ in
                            store.persist()
                        }
                }

                Section("个人统计") {
                    LabeledContent("存档架构", value: "v\(store.save.saveVersion) · 原子双备份")
                    LabeledContent("累计击杀怪物", value: "\(store.save.totalKills)")
                    LabeledContent("累计战斗场次", value: "\(store.save.totalBattles)")
                    LabeledContent("已通关最高章节", value: "第 \(store.save.highestClearedChapter) / \(GameCatalog.chapters.count) 章")
                    LabeledContent("通天塔层数", value: "第 \(store.save.skyTowerFloor) 层")
                    LabeledContent("竞技场天梯积分", value: "\(store.save.arenaRating)")
                }

                Section("体验工具") {
                    Button("解锁全部 20 个章节（自由挑战）") {
                        store.unlockAllChaptersForSandbox()
                    }
                    Button("发放测试资源大礼包 (金钻 + S装 + 全20章)") {
                        store.grantSandboxDevPack()
                    }
                }
            }
            .navigationTitle("游戏设置")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showSettings = false }
                }
            }
        }
    }

    private func formatNumber(_ n: Int) -> String {
        if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
        if n >= 10_000 { return String(format: "%.1fK", Double(n) / 1_000) }
        return "\(n)"
    }
}
