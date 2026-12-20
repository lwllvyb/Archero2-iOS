import SwiftUI

struct BattleHubView: View {
    @EnvironmentObject var store: GameStore
    let onLaunchBattle: (BattleLaunchConfig) -> Void
    let onOpenRuneRuins: () -> Void

    @State private var showDailyTasks = false
    @State private var showChapterMap = false
    @State private var quickHuntRewards: [GachaRewardItem]? = nil

    private var selectedChapter: ChapterDefinition {
        GameCatalog.chapter(for: store.save.selectedChapter)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Hero & Biome Chapter Showcase Card
                chapterShowcaseCard

                // Primary Actions (Start Battle + Quick Hunt)
                HStack(spacing: 10) {
                    Button {
                        launch(mode: .campaign)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 16, weight: .black))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("开始闯关")
                                    .font(.system(size: 16, weight: .black, design: .rounded))
                                Text("消耗 5 体力 · 第 \(selectedChapter.id) 章")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white.opacity(0.88))
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .black))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GameButtonStyle())

                    Button {
                        let res = store.performQuickHunt()
                        if !res.isEmpty { quickHuntRewards = res }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: "bolt.circle.fill")
                                .font(.system(size: 18, weight: .bold))
                            Text("游猎扫荡")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                        }
                        .frame(width: 74)
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color(red: 0.08, green: 0.54, blue: 0.48)]))
                }

                // Quick Bar: World Map, Daily Tasks & Free Supply
                HStack(spacing: 8) {
                    Button {
                        showChapterMap = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "map.fill")
                                .foregroundColor(AppTheme.cyan)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("世界地图")
                                    .font(.system(size: 12, weight: .heavy))
                                    .foregroundColor(.white)
                                Text("共 \(GameCatalog.chapters.count) 章")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(AppTheme.cyan)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .gamePanel(cornerRadius: 14, accent: AppTheme.cyan.opacity(0.38))
                    }

                    Button {
                        showDailyTasks = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "checklist")
                                .foregroundColor(AppTheme.gold)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("每日任务")
                                    .font(.system(size: 12, weight: .heavy))
                                    .foregroundColor(.white)
                                Text(store.unclaimedTaskCount > 0 ? "\(store.unclaimedTaskCount) 项可领" : "查看进度")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(store.unclaimedTaskCount > 0 ? AppTheme.gold : .white.opacity(0.6))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .gamePanel(cornerRadius: 14, accent: AppTheme.gold.opacity(store.unclaimedTaskCount > 0 ? 0.65 : 0.28))
                    }

                    Button {
                        store.claimDailyFreePack()
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: "gift.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(AppTheme.crimson)
                            Text("补给")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundColor(.white)
                        }
                        .frame(width: 58)
                        .padding(.vertical, 9)
                        .gamePanel(cornerRadius: 14, accent: AppTheme.crimson.opacity(0.42))
                    }
                }

                // MARK: - Complete Archero 2 Game Modes Deck
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("玩法副本 · 每日必刷", systemImage: "flame.fill")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Spacer()
                        Text("5 大挑战模式")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white.opacity(0.55))
                    }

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
                            ZStack {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [AppTheme.purple.opacity(0.45), AppTheme.purple.opacity(0.16)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 46, height: 46)
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AppTheme.purple.opacity(0.75), lineWidth: 1.2))
                                Image(systemName: "square.grid.3x3.fill")
                                    .font(.system(size: 21, weight: .bold))
                                    .foregroundColor(AppTheme.purple)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text("符文遗迹 · 九宫格挖宝")
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                                Text("消耗符文铲挖掘史诗与传说符文（持有 \(store.save.runeShovels) 把）")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.white.opacity(0.74))
                            }
                            Spacer()
                            Image(systemName: "chevron.right.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(AppTheme.purple.opacity(0.85))
                        }
                        .padding(12)
                        .gamePanel(cornerRadius: 16, accent: AppTheme.purple.opacity(0.55), lineWidth: 1.2)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 16)
        }
        .sheet(isPresented: $showDailyTasks) {
            dailyTasksSheet
        }
        .sheet(isPresented: $showChapterMap) {
            chapterMapSheet
        }
        .overlay {
            if let rewards = quickHuntRewards {
                GachaRewardSheet(title: "游猎扫荡战利品", rewards: rewards) {
                    quickHuntRewards = nil
                }
            }
        }
    }

    // MARK: - Chapter Showcase Card (Upgraded Biome Stage Banner)

    private var chapterShowcaseCard: some View {
        let ch = selectedChapter
        let themeColor = Color(hex: ch.themeColorHex)
        let stats = store.computePlayerStats()
        let hero = GameCatalog.heroTemplate(for: stats.activeHeroId)
        let playerPower = Int(stats.baseATK * 2.4 + stats.baseMaxHP * 0.45)
        let powerReady = playerPower >= ch.recommendedPower
        let terrainTags = GameCatalog.terrainTags(forChapterId: ch.id)

        return VStack(spacing: 11) {
            // Top Act Strip + Quick Map Button
            HStack {
                Text(GameCatalog.actTitle(forChapterId: ch.id))
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(themeColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(themeColor.opacity(0.18))
                    .cornerRadius(6)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(themeColor.opacity(0.45), lineWidth: 0.8))

                Spacer()

                Button {
                    showChapterMap = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "list.bullet.rectangle.portrait.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("选择章节 (\(store.save.unlockedChapter)/\(GameCatalog.chapters.count))")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(.white.opacity(0.92))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.10))
                    .cornerRadius(8)
                }
            }

            // Chapter Title & Prev/Next Switcher
            HStack {
                Button {
                    if store.save.selectedChapter > 1 {
                        store.save.selectedChapter -= 1
                        SoundManager.shared.play(.buttonTap)
                        store.persist()
                    }
                } label: {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(store.save.selectedChapter > 1 ? .white : .white.opacity(0.22))
                }
                .disabled(store.save.selectedChapter <= 1)

                Spacer()

                VStack(spacing: 4) {
                    Text(ch.name)
                        .font(.system(size: 19, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    HStack(spacing: 6) {
                        Text(ch.format.badgeText)
                            .font(.system(size: 10, weight: .black))
                            .foregroundColor(.black)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(themeColor)
                            .cornerRadius(5)
                        Text(ch.subtitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white.opacity(0.78))
                    }
                }

                Spacer()

                Button {
                    if store.save.selectedChapter < store.save.unlockedChapter {
                        store.save.selectedChapter += 1
                        SoundManager.shared.play(.buttonTap)
                        store.persist()
                    }
                } label: {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(store.save.selectedChapter < store.save.unlockedChapter ? .white : .white.opacity(0.22))
                }
                .disabled(store.save.selectedChapter >= store.save.unlockedChapter)
            }

            // Atmospheric Hero + Biome Stage Preview
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [themeColor.opacity(0.32), Color(hex: ch.floorColorHex), Color.black.opacity(0.55)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(themeColor.opacity(0.45), lineWidth: 1)
                    )

                VStack(spacing: 10) {
                    HStack(spacing: 14) {
                        // Hero Medallion with Glowing Halo
                        ZStack {
                            Circle()
                                .fill(RadialGradient(colors: [Color(hex: hero.primaryColorHex).opacity(0.45), .clear], center: .center, startRadius: 6, endRadius: 46))
                                .frame(width: 84, height: 84)
                            Circle()
                                .fill(Color(hex: hero.primaryColorHex).opacity(0.22))
                                .frame(width: 72, height: 72)
                                .overlay(Circle().stroke(Color(hex: hero.primaryColorHex), lineWidth: 2.5))
                            Image(systemName: hero.iconName)
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(Color(hex: hero.primaryColorHex))
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                Text(hero.name)
                                    .font(.system(size: 16, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                                Text(hero.title)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white.opacity(0.72))
                            }

                            Text("\(stats.weaponSet.displayName)套 · \(stats.weaponArchetype.displayName)")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundColor(stats.weaponSet.accentColor)

                            HStack(spacing: 6) {
                                statBadge(icon: "bolt.fill", value: "\(Int(stats.baseATK))", color: AppTheme.gold)
                                statBadge(icon: "heart.fill", value: "\(Int(stats.baseMaxHP))", color: AppTheme.emerald)
                                statBadge(
                                    icon: powerReady ? "checkmark.shield.fill" : "exclamationmark.triangle.fill",
                                    value: formatCompactPower(playerPower),
                                    color: powerReady ? AppTheme.cyan : .orange
                                )
                            }
                        }
                        Spacer()
                    }

                    // Random Terrain & Boss Preview Strip
                    HStack(spacing: 6) {
                        Image(systemName: "mountain.2.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(themeColor)
                        Text("随机地形:")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.72))
                        ForEach(terrainTags.prefix(3), id: \.self) { tag in
                            Text(tag)
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.black.opacity(0.45))
                                .cornerRadius(5)
                                .overlay(RoundedRectangle(cornerRadius: 5).stroke(themeColor.opacity(0.45), lineWidth: 0.7))
                        }
                        Spacer()
                        Text("推荐 \(ch.recommendedPower)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(powerReady ? AppTheme.emerald : .orange)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.32))
                    .cornerRadius(10)
                }
                .padding(12)
            }
        }
        .padding(14)
        .gamePanel(cornerRadius: 20, accent: themeColor.opacity(0.65), lineWidth: 1.3)
    }

    private func statBadge(icon: String, value: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Color.black.opacity(0.42))
        .cornerRadius(6)
    }

    private func formatCompactPower(_ n: Int) -> String {
        if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
        if n >= 10_000 { return String(format: "%.1fK", Double(n) / 1_000) }
        return "\(n)"
    }

    private func modeCard(title: String, subtitle: String, badge: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(color.opacity(0.22))
                            .frame(width: 34, height: 34)
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(color.opacity(0.55), lineWidth: 1))
                        Image(systemName: icon)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(color)
                    }
                    Spacer()
                    Text(badge)
                        .font(.system(size: 10, weight: .black))
                        .foregroundColor(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(color.opacity(0.34))
                        .cornerRadius(7)
                }
                Text(title)
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.74))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .gamePanel(cornerRadius: 16, accent: color.opacity(0.42), lineWidth: 1.1)
        }
    }

    // MARK: - 20-Chapter World Map Sheet (4 Acts)

    private var chapterMapSheet: some View {
        NavigationStack {
            ZStack {
                AppTheme.screenBackground
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        // World Progress Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("远征进度：已解锁 \(store.save.unlockedChapter) / \(GameCatalog.chapters.count) 章")
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                                Text("每个波次都会随机生成巨石、围墙、水域、地刺与爆裂桶地形")
                                    .font(.system(size: 11))
                                    .foregroundColor(.white.opacity(0.70))
                            }
                            Spacer()
                            if store.save.unlockedChapter < GameCatalog.chapters.count {
                                Button("全解锁体验") {
                                    store.unlockAllChaptersForSandbox()
                                }
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(AppTheme.gold)
                                .cornerRadius(9)
                            }
                        }
                        .padding(12)
                        .gamePanel(cornerRadius: 14, accent: AppTheme.gold.opacity(0.45))

                        ForEach(0..<4, id: \.self) { actIndex in
                            let startId = actIndex * 5 + 1
                            let actChapters = GameCatalog.chapters.filter { $0.id >= startId && $0.id < startId + 5 }
                            VStack(alignment: .leading, spacing: 8) {
                                Text(GameCatalog.actTitle(forChapterId: startId))
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .foregroundColor(AppTheme.gold)
                                    .padding(.leading, 4)

                                ForEach(actChapters) { ch in
                                    let unlocked = ch.id <= store.save.unlockedChapter
                                    let cleared = ch.id <= store.save.highestClearedChapter
                                    let isSelected = ch.id == store.save.selectedChapter
                                    let chColor = Color(hex: ch.themeColorHex)

                                    Button {
                                        guard unlocked else {
                                            store.showToast("通关上一章或点击上方「全解锁体验」即可挑战")
                                            return
                                        }
                                        store.save.selectedChapter = ch.id
                                        store.persist()
                                        SoundManager.shared.play(.buttonTap)
                                        showChapterMap = false
                                    } label: {
                                        HStack(spacing: 12) {
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(unlocked ? chColor : Color.gray.opacity(0.35))
                                                .frame(width: 5, height: 50)

                                            VStack(alignment: .leading, spacing: 4) {
                                                HStack(spacing: 6) {
                                                    Text(ch.name)
                                                        .font(.system(size: 14, weight: .black, design: .rounded))
                                                        .foregroundColor(unlocked ? .white : .white.opacity(0.45))
                                                    Text(ch.format.badgeText)
                                                        .font(.system(size: 9, weight: .black))
                                                        .foregroundColor(.black)
                                                        .padding(.horizontal, 5)
                                                        .padding(.vertical, 1.5)
                                                        .background(unlocked ? chColor : Color.gray)
                                                        .cornerRadius(4)
                                                }
                                                Text("\(ch.subtitle) · 推荐战力 \(ch.recommendedPower)")
                                                    .font(.system(size: 11))
                                                    .foregroundColor(.white.opacity(unlocked ? 0.72 : 0.35))
                                                HStack(spacing: 5) {
                                                    ForEach(GameCatalog.terrainTags(forChapterId: ch.id).prefix(3), id: \.self) { t in
                                                        Text(t)
                                                            .font(.system(size: 9, weight: .bold))
                                                            .foregroundColor(unlocked ? chColor : .gray)
                                                            .padding(.horizontal, 5)
                                                            .padding(.vertical, 1)
                                                            .background(chColor.opacity(unlocked ? 0.16 : 0.06))
                                                            .cornerRadius(4)
                                                    }
                                                }
                                            }
                                            Spacer()

                                            if isSelected {
                                                Text("当前选中")
                                                    .font(.system(size: 10, weight: .black))
                                                    .foregroundColor(.black)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background(AppTheme.gold)
                                                    .cornerRadius(8)
                                            } else if cleared {
                                                Image(systemName: "checkmark.seal.fill")
                                                    .font(.system(size: 18))
                                                    .foregroundColor(AppTheme.emerald)
                                            } else if !unlocked {
                                                Image(systemName: "lock.fill")
                                                    .font(.system(size: 15))
                                                    .foregroundColor(.white.opacity(0.38))
                                            } else {
                                                Image(systemName: "chevron.right")
                                                    .foregroundColor(.white.opacity(0.55))
                                            }
                                        }
                                        .padding(11)
                                        .gamePanel(
                                            cornerRadius: 14,
                                            accent: isSelected ? AppTheme.gold : (unlocked ? chColor.opacity(0.45) : .white.opacity(0.1)),
                                            lineWidth: isSelected ? 1.8 : 1.0
                                        )
                                    }
                                }
                            }
                        }
                    }
                    .padding(14)
                }
            }
            .navigationTitle("世界地图 · 20 大章节")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { showChapterMap = false }
                }
            }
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
