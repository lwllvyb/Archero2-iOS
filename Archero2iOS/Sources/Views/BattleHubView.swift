import SwiftUI

struct BattleHubView: View {
    @EnvironmentObject var store: GameStore
    let onLaunchBattle: (BattleLaunchConfig) -> Void
    let onOpenRuneRuins: () -> Void

    @State private var showDailyTasks = false
    @State private var quickHuntRewards: [GachaRewardItem]? = nil

    private var selectedChapter: ChapterDefinition {
        GameCatalog.chapter(for: store.save.selectedChapter)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                // Hero & Chapter Showcase Card
                chapterShowcaseCard

                // Primary Actions (Start Battle + Quick Hunt + Daily Tasks)
                HStack(spacing: 10) {
                    Button {
                        launch(mode: .campaign)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                            Text("开始闯关 (5体力)")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GameButtonStyle())

                    Button {
                        let res = store.performQuickHunt()
                        if !res.isEmpty { quickHuntRewards = res }
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: "bolt.circle.fill")
                            Text("游猎扫荡")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .frame(width: 72)
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color.teal]))
                }

                // Quick Bar: Daily Tasks & Free Supply
                HStack(spacing: 10) {
                    Button {
                        showDailyTasks = true
                    } label: {
                        HStack {
                            Image(systemName: "checklist")
                                .foregroundColor(AppTheme.gold)
                            Text("每日任务")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                            if store.unclaimedTaskCount > 0 {
                                Text("\(store.unclaimedTaskCount)可领")
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(AppTheme.gold)
                                    .cornerRadius(8)
                            }
                        }
                        .padding(12)
                        .background(AppTheme.cardBg)
                        .cornerRadius(14)
                    }

                    Button {
                        store.claimDailyFreePack()
                    } label: {
                        HStack {
                            Image(systemName: "gift.fill")
                                .foregroundColor(AppTheme.crimson)
                            Text("每日补给")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .padding(12)
                        .background(AppTheme.cardBg)
                        .cornerRadius(14)
                    }
                }

                // MARK: - Complete Archero 2 Game Modes Deck
                VStack(alignment: .leading, spacing: 10) {
                    Text("玩法副本 · 每日必刷")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        modeCard(
                            title: "通天塔",
                            subtitle: "当前第 \(store.save.skyTowerFloor) 层 · 5层结算",
                            badge: "门票 \(store.save.towerTickets)",
                            icon: "building.columns.fill",
                            color: AppTheme.cyan
                        ) {
                            launch(mode: .skyTower)
                        }

                        modeCard(
                            title: "竞技场 PVP",
                            subtitle: "积分 \(store.save.arenaRating) · 3倍速全自动",
                            badge: "门票 \(store.save.arenaTickets)",
                            icon: "trophy.fill",
                            color: AppTheme.gold
                        ) {
                            launch(mode: .pvpArena)
                        }

                        modeCard(
                            title: "封印之战",
                            subtitle: "120s Boss输出 · 纪录 \(store.save.sealBestDamage)",
                            badge: "剩余 \(store.save.sealAttemptsLeft)次",
                            icon: "flame.circle.fill",
                            color: AppTheme.crimson
                        ) {
                            launch(mode: .sealBattle)
                        }

                        modeCard(
                            title: "金币洞窟",
                            subtitle: "10波海量金币 + 幸运转盘",
                            badge: "剩余 \(store.save.goldCaveAttemptsLeft)次",
                            icon: "bitcoinsign.circle.fill",
                            color: Color.orange
                        ) {
                            launch(mode: .goldCave)
                        }
                    }

                    // Rune Ruins full-width banner
                    Button {
                        onOpenRuneRuins()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "square.grid.3x3.fill")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(AppTheme.purple)
                                .frame(width: 44, height: 44)
                                .background(AppTheme.purple.opacity(0.2))
                                .cornerRadius(12)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("符文遗迹 · 九宫格挖宝")
                                    .font(.system(size: 15, weight: .heavy))
                                    .foregroundColor(.white)
                                Text("消耗符文铲挖掘史诗与传说符文（当前持有 \(store.save.runeShovels) 把）")
                                    .font(.system(size: 11))
                                    .foregroundColor(.white.opacity(0.72))
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.white.opacity(0.5))
                        }
                        .padding(12)
                        .background(AppTheme.cardBg)
                        .cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.purple.opacity(0.45), lineWidth: 1))
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 22)
        }
        .sheet(isPresented: $showDailyTasks) {
            dailyTasksSheet
        }
        .overlay {
            if let rewards = quickHuntRewards {
                GachaRewardSheet(title: "游猎扫荡战利品", rewards: rewards) {
                    quickHuntRewards = nil
                }
            }
        }
    }

    // MARK: - Chapter Showcase

    private var chapterShowcaseCard: some View {
        let ch = selectedChapter
        let stats = store.computePlayerStats()
        let hero = GameCatalog.heroTemplate(for: stats.activeHeroId)

        return VStack(spacing: 12) {
            HStack {
                Button {
                    if store.save.selectedChapter > 1 {
                        store.save.selectedChapter -= 1
                        store.persist()
                    }
                } label: {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.system(size: 26))
                        .foregroundColor(store.save.selectedChapter > 1 ? .white : .white.opacity(0.25))
                }
                .disabled(store.save.selectedChapter <= 1)

                Spacer()

                VStack(spacing: 4) {
                    Text(ch.name)
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    HStack(spacing: 6) {
                        Text(ch.format.badgeText)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color(hex: ch.themeColorHex))
                            .cornerRadius(5)
                        Text(ch.subtitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                    }
                }

                Spacer()

                Button {
                    if store.save.selectedChapter < store.save.unlockedChapter {
                        store.save.selectedChapter += 1
                        store.persist()
                    }
                } label: {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 26))
                        .foregroundColor(store.save.selectedChapter < store.save.unlockedChapter ? .white : .white.opacity(0.25))
                }
                .disabled(store.save.selectedChapter >= store.save.unlockedChapter)
            }

            // Visual Hero & Build Preview
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: ch.themeColorHex).opacity(0.28), Color(hex: ch.floorColorHex)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 146)

                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: hero.primaryColorHex).opacity(0.25))
                            .frame(width: 82, height: 82)
                            .overlay(Circle().stroke(Color(hex: hero.primaryColorHex), lineWidth: 2.5))
                        Image(systemName: hero.iconName)
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(Color(hex: hero.primaryColorHex))
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        Text("\(hero.name) · \(hero.title)")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundColor(.white)
                        Text("当前流派：\(stats.weaponSet.displayName)套 · \(stats.weaponArchetype.displayName)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(stats.weaponSet.accentColor)
                        HStack(spacing: 12) {
                            Label("攻 \(Int(stats.baseATK))", systemImage: "bolt.fill")
                                .foregroundColor(AppTheme.gold)
                            Label("血 \(Int(stats.baseMaxHP))", systemImage: "heart.fill")
                                .foregroundColor(AppTheme.emerald)
                        }
                        .font(.system(size: 12, weight: .bold))
                        Text("推荐战力 \(ch.recommendedPower) · 已通关至第 \(store.save.highestClearedChapter) 章")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.68))
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(14)
        .background(AppTheme.cardBg)
        .cornerRadius(18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color(hex: ch.themeColorHex).opacity(0.45), lineWidth: 1.2))
    }

    private func modeCard(title: String, subtitle: String, badge: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(color)
                    Spacer()
                    Text(badge)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(color.opacity(0.32))
                        .cornerRadius(6)
                }
                Text(title)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.72))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.cardBg)
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.35), lineWidth: 1))
        }
    }

    private var dailyTasksSheet: some View {
        NavigationStack {
            List {
                ForEach(store.save.dailyTasks) { task in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(task.title)
                                .font(.system(size: 14, weight: .bold))
                            Text("进度 \(task.currentCount)/\(task.targetCount) · 奖励 \(task.rewardGold)金币 + \(task.rewardGems)钻")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        if task.claimed {
                            Text("已领取")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.secondary)
                        } else if task.currentCount >= task.targetCount {
                            Button("领取") {
                                store.claimTask(task)
                            }
                            .buttonStyle(.borderedProminent)
                        } else {
                            Text("进行中")
                                .font(.system(size: 12))
                                .foregroundColor(.orange)
                        }
                    }
                }
            }
            .navigationTitle("每日任务与奖励")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { showDailyTasks = false }
                }
            }
        }
    }

    private func launch(mode: GameMode) {
        guard store.canStartBattle(mode: mode) else { return }
        let mod = mode == .skyTower
            ? GameCatalog.skyTowerModifiers[(store.save.skyTowerFloor / 5) % GameCatalog.skyTowerModifiers.count]
            : nil
        let cfg = BattleLaunchConfig(
            mode: mode,
            chapter: selectedChapter,
            towerFloor: store.save.skyTowerFloor,
            towerModifier: mod,
            playerStats: store.computePlayerStats(),
            damageNumbersEnabled: store.save.damageNumbersEnabled,
            shakeStrength: store.save.shakeStrength,
            reduceFlashing: store.save.reduceFlashing,
            reduceCameraMotion: store.save.reduceCameraMotion
        )
        onLaunchBattle(cfg)
    }
}
