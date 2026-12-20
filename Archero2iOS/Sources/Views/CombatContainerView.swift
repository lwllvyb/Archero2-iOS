import SwiftUI
import SpriteKit

struct CombatContainerView: View {
    @EnvironmentObject var store: GameStore
    let config: BattleLaunchConfig
    let onExit: () -> Void

    @StateObject private var hud = CombatHUDModel()
    @State private var scene: ArcheroCombatScene?
    @State private var showPauseMenu = false
    @State private var hitVignetteAlpha: Double = 0
    @State private var delayedPlayerHPRatio: Double = 1.0
    @State private var delayedBossHPRatio: Double = 1.0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let activeScene = scene {
                    SpriteView(scene: activeScene, options: [.ignoresSiblingOrder])
                        .ignoresSafeArea()
                } else {
                    AppTheme.bgDark.ignoresSafeArea()
                }

                // MARK: - Screen-Edge Damage Vignette & Low-HP Warning (game-feel + WCAG accessibility)
                damageVignetteOverlay
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                // MARK: - Top HUD Overlay
                VStack(spacing: 6) {
                    topHUDHeader
                    if let bossName = hud.bossName {
                        bossBarView(name: bossName, hp: hud.bossHP, maxHP: hud.bossMaxHP, color: AppTheme.crimson)
                    } else if let rivalName = hud.opponentHeroName {
                        bossBarView(name: rivalName, hp: hud.opponentHP, maxHP: hud.opponentMaxHP, color: AppTheme.purple)
                    }

                    if let msg = hud.bannerMessage {
                        Text(msg)
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.75))
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.gold, lineWidth: 1))
                            .transition(.opacity)
                    }

                    Spacer()

                    if hud.portalReady {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up.circle.fill")
                            Text("本波已清空！向上走入传送门进入下一波")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppTheme.emerald)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.76))
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.emerald.opacity(0.6), lineWidth: 1))
                    }

                    bottomHUDStrip
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 10)

                // MARK: - Skill Offer Modal (LevelUp / Valkyrie / Angel / Devil / Wheel)
                if let offer = hud.pendingOffer {
                    skillOfferOverlay(offer)
                }

                // MARK: - Pause Menu
                if showPauseMenu {
                    pauseOverlay
                }

                // MARK: - Result Settlement Screen
                if let result = hud.resultSummary {
                    battleResultOverlay(result)
                }
            }
            .onAppear {
                if scene == nil {
                    let s = ArcheroCombatScene(
                        size: geo.size,
                        config: config,
                        hud: hud,
                        safeTopInset: geo.safeAreaInsets.top,
                        safeBottomInset: geo.safeAreaInsets.bottom
                    )
                    s.onBattleFinished = { victory, waves, total, kills, dmg, dur, gold in
                        DispatchQueue.main.async {
                            let summary = store.settleBattle(
                                mode: config.mode,
                                chapter: config.chapter,
                                victory: victory,
                                wavesCleared: waves,
                                totalWaves: total,
                                kills: kills,
                                totalDamageDealt: dmg,
                                durationSeconds: dur,
                                goldPickedUp: gold
                            )
                            hud.resultSummary = summary
                        }
                    }
                    scene = s
                }
            }
            .onChange(of: hud.damageFlashToken) { _, _ in
                let peak = store.save.reduceFlashing ? 0.16 : 0.42
                withAnimation(.easeOut(duration: 0.06)) {
                    hitVignetteAlpha = peak
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    withAnimation(.easeOut(duration: 0.28)) {
                        hitVignetteAlpha = 0
                    }
                }
            }
            .onChange(of: hud.currentHP) { _, newHP in
                let ratio = max(0, min(1, newHP / max(1, hud.maxHP)))
                if ratio > delayedPlayerHPRatio {
                    delayedPlayerHPRatio = ratio
                } else {
                    withAnimation(.easeOut(duration: 0.48)) {
                        delayedPlayerHPRatio = ratio
                    }
                }
            }
            .onChange(of: hud.bossHP) { _, newBossHP in
                let ratio = max(0, min(1, newBossHP / max(1, hud.bossMaxHP)))
                if ratio > delayedBossHPRatio {
                    delayedBossHPRatio = ratio
                } else {
                    withAnimation(.easeOut(duration: 0.42)) {
                        delayedBossHPRatio = ratio
                    }
                }
            }
        }
        .statusBarHidden(true)
    }

    private var damageVignetteOverlay: some View {
        let lowAlpha: Double = hud.lowHPWarning ? (store.save.reduceFlashing ? 0.12 : 0.22) : 0
        let totalAlpha = max(hitVignetteAlpha, lowAlpha)
        return RoundedRectangle(cornerRadius: 0)
            .strokeBorder(
                LinearGradient(
                    colors: [Color.red.opacity(totalAlpha), Color.red.opacity(totalAlpha * 0.45)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: hitVignetteAlpha > 0.05 ? 20 : 12
            )
            .background(Color.red.opacity(store.save.reduceFlashing ? 0 : hitVignetteAlpha * 0.22))
            .animation(.easeOut(duration: 0.25), value: hud.lowHPWarning)
    }

    // MARK: - HUD Components

    private var topHUDHeader: some View {
        VStack(spacing: 5) {
            HStack(spacing: 8) {
                // Pause
                Button {
                    showPauseMenu = true
                    scene?.setPausedByUI(true)
                } label: {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.black.opacity(0.55))
                        .cornerRadius(10)
                }

                    // Wave / Timer + Live Stats Pill
                VStack(alignment: .leading, spacing: 2) {
                    if let rem = hud.remainingSeconds {
                        Text(String(format: "%@ · 剩余 %02d:%02d", config.mode.displayName, rem / 60, rem % 60))
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundColor(AppTheme.gold)
                    } else {
                        Text("\(config.mode == .skyTower ? "通天塔 \(config.towerFloor)层" : config.chapter.name) · 波次 \(hud.currentWave)/\(hud.totalWaves)")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }

                    HStack(spacing: 8) {
                        Label("\(hud.goldCollected)", systemImage: "bitcoinsign.circle.fill")
                            .foregroundColor(AppTheme.gold)
                        Label("\(hud.killsCount)", systemImage: "flame.fill")
                            .foregroundColor(.orange)
                        if config.mode == .sealBattle {
                            Text("总伤 \(formatCompact(hud.totalDamageDealt))")
                                .foregroundColor(AppTheme.cyan)
                        } else if hud.liveDPS > 0 {
                            Text("DPS \(formatCompact(hud.liveDPS))")
                                .foregroundColor(.white.opacity(0.75))
                        }
                        if hud.comboCount > 1 {
                            let comboColor: Color = hud.comboCount >= 20 ? AppTheme.crimson : (hud.comboCount >= 10 ? AppTheme.gold : AppTheme.cyan)
                            Text("\(hud.comboCount) 连击")
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .foregroundColor(.black)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(comboColor)
                                .cornerRadius(5)
                        }
                    }
                    .font(.system(size: 11, weight: .bold))
                }

                Spacer()

                // Auto-Battle Toggle & Speed (1x/2x/3x)
                HStack(spacing: 6) {
                    Button {
                        scene?.cycleSpeedMultiplier()
                    } label: {
                        Text("\(hud.speedMultiplier)x")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundColor(hud.speedMultiplier > 1 ? .black : .white)
                            .frame(width: 34, height: 32)
                            .background(hud.speedMultiplier > 1 ? AppTheme.gold : Color.black.opacity(0.55))
                            .cornerRadius(9)
                    }

                    if config.mode != .pvpArena {
                        Button {
                            scene?.toggleAutoBattle()
                        } label: {
                            Text(hud.isAutoBattle ? "自动" : "手动")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(hud.isAutoBattle ? .black : .white)
                                .padding(.horizontal, 8)
                                .frame(height: 32)
                                .background(hud.isAutoBattle ? AppTheme.emerald : Color.black.opacity(0.55))
                                .cornerRadius(9)
                        }
                    }
                }
            }

            // Player HP + Shield Bar
            HStack(spacing: 8) {
                Text("Lv.\(hud.runLevel)")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(AppTheme.cyan)
                    .cornerRadius(6)

                GeometryReader { g in
                    let curRatio = max(0, min(1, hud.currentHP / max(1, hud.maxHP)))
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.black.opacity(0.65))
                        // Delayed damage trail bar (game-ui-ux + game-feel readability)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.65))
                            .frame(width: g.size.width * max(curRatio, delayedPlayerHPRatio))
                        RoundedRectangle(cornerRadius: 6)
                            .fill(
                                LinearGradient(
                                    colors: hud.lowHPWarning ? [AppTheme.crimson, .orange] : [AppTheme.emerald, Color.green],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: g.size.width * curRatio)
                            .animation(.easeOut(duration: 0.10), value: curRatio)
                        HStack {
                            Text("HP \(Int(hud.currentHP))/\(Int(hud.maxHP))")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(.white)
                            Spacer()
                            if hud.shieldStacks > 0 {
                                Label("\(hud.shieldStacks)", systemImage: "shield.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(AppTheme.cyan)
                            }
                        }
                        .padding(.horizontal, 6)
                    }
                }
                .frame(height: 18)
            }

            // EXP Bar + Procedural Terrain Indicator Strip
            HStack(spacing: 8) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.black.opacity(0.55))
                        Capsule().fill(
                            LinearGradient(colors: [AppTheme.cyan, AppTheme.purple], startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: g.size.width * max(0, min(1, hud.currentExp / max(1, hud.expToNextLevel))))
                    }
                }
                .frame(height: 5)

                if !hud.terrainLayoutName.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "mountain.2.fill")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(AppTheme.gold)
                        Text(hud.terrainLayoutName)
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundColor(.white.opacity(0.86))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.10))
                    .cornerRadius(5)
                }
            }
        }
        .padding(9)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Color(red: 0.06, green: 0.08, blue: 0.14).opacity(0.76))
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                )
        )
    }

    private func bossBarView(name: String, hp: Double, maxHP: Double, color: Color) -> some View {
        VStack(spacing: 3) {
            HStack {
                Text(name)
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundColor(.white)
                Spacer()
                Text("\(Int(hp)) / \(Int(maxHP))")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.85))
            }
            GeometryReader { g in
                let curRatio = max(0, min(1, hp / max(1, maxHP)))
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.7))
                    Capsule().fill(Color.white.opacity(0.55))
                        .frame(width: g.size.width * max(curRatio, delayedBossHPRatio))
                    Capsule().fill(color)
                        .frame(width: g.size.width * curRatio)
                        .animation(.easeOut(duration: 0.10), value: curRatio)
                }
            }
            .frame(height: 9)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.58))
        .cornerRadius(10)
    }

    private var bottomHUDStrip: some View {
        HStack {
            if !hud.activeSkillIds.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(hud.activeSkillIds.prefix(12), id: \.self) { sid in
                            let sk = GameCatalog.skill(for: sid)
                            let stacks = hud.activeSkillCounts[sid] ?? 1
                            ZStack(alignment: .bottomTrailing) {
                                Image(systemName: sk.iconName)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(sk.rarity.color)
                                    .frame(width: 28, height: 28)
                                    .background(Color(red: 0.07, green: 0.09, blue: 0.15).opacity(0.84))
                                    .cornerRadius(8)
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(sk.rarity.color.opacity(0.85), lineWidth: 1.2))
                                if stacks > 1 {
                                    Text("×\(stacks)")
                                        .font(.system(size: 8, weight: .black, design: .rounded))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 3)
                                        .background(AppTheme.gold)
                                        .cornerRadius(3)
                                        .offset(x: 2, y: 2)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            } else {
                HStack(spacing: 5) {
                    Image(systemName: "hand.draw.fill")
                        .foregroundColor(AppTheme.cyan)
                    Text("拖动摇杆灵活走位 · 松手自动锁定射击 · 击爆红桶可清群怪")
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.75))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.black.opacity(0.45))
                .cornerRadius(8)
            }
            Spacer()
        }
    }

    // MARK: - Skill Offer Modal

    private func skillOfferOverlay(_ offer: SkillOfferModal) -> some View {
        let accent: Color = offer.provider == .devil ? AppTheme.crimson : (offer.provider == .angel ? AppTheme.cyan : AppTheme.gold)
        return ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            RadialGradient(colors: [accent.opacity(0.24), .clear], center: .center, startRadius: 20, endRadius: 260)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                VStack(spacing: 5) {
                    HStack(spacing: 6) {
                        Image(systemName: offer.provider == .devil ? "flame.fill" : "sparkles")
                            .foregroundColor(accent)
                        Text(offer.provider.title)
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundColor(accent)
                        Image(systemName: offer.provider == .devil ? "flame.fill" : "sparkles")
                            .foregroundColor(accent)
                    }
                    Text(offer.provider.subtitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.80))
                }

                VStack(spacing: 10) {
                    ForEach(offer.skills) { skill in
                        let devilCost = offer.devilHPCosts[skill.id]
                        let ownedStacks = hud.activeSkillCounts[skill.id] ?? 0
                        Button {
                            scene?.selectSkillFromOffer(skill, devilCostHP: devilCost)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [skill.rarity.color.opacity(0.35), skill.rarity.color.opacity(0.12)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .frame(width: 54, height: 54)
                                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(skill.rarity.color, lineWidth: 2))
                                        .shadow(color: skill.rarity.color.opacity(0.42), radius: 6, y: 2)
                                    Image(systemName: skill.iconName)
                                        .font(.system(size: 23, weight: .bold))
                                        .foregroundColor(skill.rarity.color)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(skill.name)
                                            .font(.system(size: 16, weight: .black, design: .rounded))
                                            .foregroundColor(.white)
                                        Text(skill.rarity.displayName)
                                            .font(.system(size: 10, weight: .black))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(skill.rarity.color)
                                            .cornerRadius(4)
                                        if ownedStacks > 0 {
                                            Text("已拥有 ×\(ownedStacks)")
                                                .font(.system(size: 9, weight: .black))
                                                .foregroundColor(.black)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1.5)
                                                .background(AppTheme.gold)
                                                .cornerRadius(4)
                                        }
                                    }
                                    Text(skill.subtitle)
                                        .font(.system(size: 12, weight: .heavy))
                                        .foregroundColor(AppTheme.gold)
                                    Text(skill.description)
                                        .font(.system(size: 11))
                                        .foregroundColor(.white.opacity(0.76))
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    if let hpCost = devilCost {
                                        Text("代价：永久扣除 \(hpCost) 点本局最大生命")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(AppTheme.crimson)
                                    }
                                }
                                Spacer()
                            }
                            .padding(12)
                            .gamePanel(cornerRadius: 15, accent: skill.rarity.color.opacity(0.78), lineWidth: 1.5)
                        }
                    }
                }

                if offer.provider == .devil {
                    Button("拒绝恶魔交易") {
                        scene?.declineDevilOffer()
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.82))
                    .padding(.vertical, 8)
                }
            }
            .padding(18)
            .gamePanel(cornerRadius: 24, accent: accent.opacity(0.65), lineWidth: 1.6)
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Pause Overlay

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("战斗暂停")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(.white)

                if !hud.activeSkillIds.isEmpty {
                    Text("已装配技能 (\(hud.activeSkillIds.count))")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(AppTheme.gold)
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 90))], spacing: 8) {
                            ForEach(hud.activeSkillIds, id: \.self) { sid in
                                let sk = GameCatalog.skill(for: sid)
                                HStack(spacing: 4) {
                                    Image(systemName: sk.iconName)
                                        .foregroundColor(sk.rarity.color)
                                    Text(sk.name)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                }
                                .padding(6)
                                .frame(maxWidth: .infinity)
                                .background(AppTheme.cardBg)
                                .cornerRadius(8)
                            }
                        }
                    }
                    .frame(maxHeight: min(160, CGFloat(max(1, (hud.activeSkillIds.count + 2) / 3)) * 42))
                }

                VStack(spacing: 8) {
                    HStack {
                        Text("震动强度 \(Int(store.save.shakeStrength * 100))%")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white.opacity(0.85))
                        Slider(value: $store.save.shakeStrength, in: 0...1, step: 0.05)
                            .tint(AppTheme.gold)
                            .onChange(of: store.save.shakeStrength) { _, _ in
                                syncRuntimeCombatSettings()
                            }
                    }
                    HStack(spacing: 12) {
                        Toggle("减闪烁", isOn: $store.save.reduceFlashing)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .tint(AppTheme.cyan)
                            .onChange(of: store.save.reduceFlashing) { _, _ in
                                syncRuntimeCombatSettings()
                            }
                        Toggle("减晃动", isOn: $store.save.reduceCameraMotion)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .tint(AppTheme.cyan)
                            .onChange(of: store.save.reduceCameraMotion) { _, _ in
                                syncRuntimeCombatSettings()
                            }
                    }
                }
                .padding(10)
                .background(AppTheme.cardBg)
                .cornerRadius(12)

                HStack(spacing: 12) {
                    Button("退出结算") {
                        showPauseMenu = false
                        scene?.surrenderAndFinish()
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.crimson, Color.red.opacity(0.8)]))

                    Button("继续战斗") {
                        showPauseMenu = false
                        scene?.setPausedByUI(false)
                    }
                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color.green]))
                }
            }
            .padding(20)
            .background(AppTheme.cardElevated)
            .cornerRadius(20)
            .padding(24)
        }
    }

    private func syncRuntimeCombatSettings() {
        scene?.applyRuntimeSettings(
            shakeStrength: store.save.shakeStrength,
            reduceFlashing: store.save.reduceFlashing,
            reduceCameraMotion: store.save.reduceCameraMotion
        )
        store.persist()
    }

    // MARK: - Battle Result Settlement

    private func battleResultOverlay(_ res: BattleResultSummary) -> some View {
        let accent = res.victory ? AppTheme.gold : AppTheme.crimson
        return ZStack {
            Color.black.opacity(0.86).ignoresSafeArea()
            RadialGradient(colors: [accent.opacity(0.26), .clear], center: .center, startRadius: 16, endRadius: 260)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(accent.opacity(0.22))
                        .frame(width: 64, height: 64)
                        .overlay(Circle().stroke(accent, lineWidth: 2))
                    Image(systemName: res.victory ? "trophy.fill" : "shield.slash.fill")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(accent)
                }

                Text(res.victory ? "战斗胜利！" : "挑战结束")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(accent)

                HStack(spacing: 12) {
                    statPill(title: "波次", value: "\(res.wavesCleared)/\(res.totalWaves)")
                    statPill(title: "击败", value: "\(res.kills)")
                    statPill(title: "总伤害", value: formatCompact(res.totalDamageDealt))
                }

                if let delta = res.arenaRatingDelta {
                    Text("竞技场积分 \(delta >= 0 ? "+\(delta)" : "\(delta)")")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundColor(delta >= 0 ? AppTheme.emerald : AppTheme.crimson)
                }
                if let floor = res.newTowerFloor {
                    Text("通天塔晋升至第 \(floor) 层！并返还门票 + 2 符文铲")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(AppTheme.cyan)
                }
                if res.sealNewRecord {
                    Text("刷新封印之战最高伤害纪录！")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(AppTheme.gold)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("战利品收获")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white.opacity(0.75))

                    HStack(spacing: 12) {
                        Label("+\(res.rewardGold) 金币", systemImage: "bitcoinsign.circle.fill")
                            .foregroundColor(AppTheme.gold)
                        Label("+\(res.rewardGems) 钻石", systemImage: "diamond.fill")
                            .foregroundColor(AppTheme.cyan)
                    }
                    .font(.system(size: 14, weight: .heavy))

                    if !res.droppedGear.isEmpty || !res.droppedRunes.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(res.droppedGear) { gear in
                                    VStack(spacing: 3) {
                                        Image(systemName: gear.template.slot.iconName)
                                            .foregroundColor(gear.rarity.color)
                                        Text(gear.template.name)
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                    .padding(8)
                                    .background(AppTheme.cardBg)
                                    .cornerRadius(10)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(gear.rarity.color, lineWidth: 1))
                                }
                                ForEach(res.droppedRunes) { rune in
                                    VStack(spacing: 3) {
                                        Image(systemName: rune.template.iconName)
                                            .foregroundColor(rune.rarity.color)
                                        Text(rune.template.name)
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                    .padding(8)
                                    .background(AppTheme.cardBg)
                                    .cornerRadius(10)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(rune.rarity.color, lineWidth: 1))
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(AppTheme.cardBg)
                .cornerRadius(14)

                Button("返回主城") {
                    onExit()
                }
                .buttonStyle(GameButtonStyle())
            }
            .padding(20)
            .background(AppTheme.cardElevated)
            .cornerRadius(22)
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(AppTheme.gold.opacity(0.6), lineWidth: 1.5))
            .padding(20)
        }
    }

    private func statPill(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(AppTheme.cardBg)
        .cornerRadius(10)
    }

    private func formatCompact(_ n: Int) -> String {
        if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
        if n >= 10_000 { return String(format: "%.1fK", Double(n) / 1_000) }
        return "\(n)"
    }
}
