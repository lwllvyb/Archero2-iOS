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
            AppTheme.bgDark.ignoresSafeArea()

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
                    Text(toast)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.86))
                        .cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.gold, lineWidth: 1))
                        .padding(.top, 54)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.easeInOut(duration: 0.2), value: store.toastMessage)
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
        HStack(spacing: 8) {
            // Player Level
            HStack(spacing: 4) {
                Image(systemName: "star.circle.fill")
                    .foregroundColor(AppTheme.gold)
                Text("Lv.\(store.save.playerLevel)")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(AppTheme.cardBg)
            .cornerRadius(10)

            // Energy (tap to free refill)
            Button {
                store.refillEnergyFree()
            } label: {
                resourcePill(icon: "bolt.fill", text: "\(store.save.energy)/\(store.save.maxEnergy)", color: AppTheme.emerald)
            }

            resourcePill(icon: "bitcoinsign.circle.fill", text: formatNumber(store.save.gold), color: AppTheme.gold)
            resourcePill(icon: "diamond.fill", text: formatNumber(store.save.gems), color: AppTheme.cyan)

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 32, height: 32)
                    .background(AppTheme.cardBg)
                    .cornerRadius(10)
            }
        }
        .padding(.horizontal, 14)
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
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(AppTheme.cardBg)
        .cornerRadius(10)
    }

    private var bottomTabBar: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases, id: \.self) { tab in
                let isSelected = selectedTab == tab
                Button {
                    selectedTab = tab
                    SoundManager.shared.play(.buttonTap)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: isSelected ? 20 : 17, weight: .bold))
                            .foregroundColor(isSelected ? AppTheme.gold : .white.opacity(0.55))
                        Text(tab.title)
                            .font(.system(size: 10, weight: isSelected ? .black : .semibold))
                            .foregroundColor(isSelected ? AppTheme.gold : .white.opacity(0.55))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(isSelected ? AppTheme.gold.opacity(0.14) : Color.clear)
                    .cornerRadius(12)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .background(AppTheme.cardBg)
        .overlay(Divider().background(Color.white.opacity(0.12)), alignment: .top)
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
                    LabeledContent("已通关最高章节", value: "第 \(store.save.highestClearedChapter) 章")
                    LabeledContent("通天塔层数", value: "第 \(store.save.skyTowerFloor) 层")
                    LabeledContent("竞技场天梯积分", value: "\(store.save.arenaRating)")
                }

                Section("体验工具") {
                    Button("发放测试资源大礼包 (金钻 + S装)") {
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
