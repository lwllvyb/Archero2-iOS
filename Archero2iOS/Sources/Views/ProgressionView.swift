import SwiftUI

struct ProgressionView: View {
    @EnvironmentObject var store: GameStore
    @State private var section: Int = 0
    @State private var lastDrawnTalent: TalentCardTemplate? = nil
    @State private var artifactPullResult: [GachaRewardItem]? = nil

    var body: some View {
        VStack(spacing: 12) {
            Picker("成长模块", selection: $section) {
                Text("英雄角色").tag(0)
                Text("天赋卡片").tag(1)
                Text("圣物图鉴").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 14)

            ScrollView(showsIndicators: false) {
                if section == 0 {
                    heroesSection
                } else if section == 1 {
                    talentsSection
                } else {
                    artifactsSection
                }
            }
        }
        .overlay {
            if let rewards = artifactPullResult {
                GachaRewardSheet(title: "圣物祈愿获得", rewards: rewards) {
                    artifactPullResult = nil
                }
            }
        }
    }

    // MARK: - Heroes & Resonance

    private var heroesSection: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("英雄出战 & 角色共鸣")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundColor(.white)
                    Text("最多选择 2 名已解锁英雄进行共鸣，共享 25% 基础属性与专属被动！")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.68))
                }
                Spacer()
            }
            .padding(.horizontal, 14)

            ForEach(GameCatalog.heroTemplates) { hero in
                let prog = store.save.heroProgress[hero.id] ?? HeroProgress(unlocked: false, level: 1, stars: 0, shards: 0)
                let isActive = store.save.activeHeroId == hero.id
                let isResonating = store.save.resonanceHeroIds.contains(hero.id)

                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(hex: hero.primaryColorHex).opacity(0.24))
                            .frame(width: 58, height: 58)
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: hero.primaryColorHex), lineWidth: 2))
                        Image(systemName: hero.iconName)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(Color(hex: hero.primaryColorHex))
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(hero.name)
                                .font(.system(size: 15, weight: .heavy))
                                .foregroundColor(.white)
                            RarityBadgeView(rarity: hero.rarity)
                            if prog.unlocked {
                                Text("Lv.\(prog.level) · \(prog.stars)★")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(AppTheme.gold)
                            }
                        }
                        Text("\(hero.passiveName)：\(hero.passiveDescription)")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.76))
                            .lineLimit(2)

                        HStack(spacing: 8) {
                            if !prog.unlocked {
                                Button("解锁 (\(hero.unlockCostGems)钻)") {
                                    store.unlockOrUpgradeHero(hero)
                                }
                                .buttonStyle(GameButtonStyle(gradient: [AppTheme.cyan, Color.blue], cornerRadius: 9))
                            } else {
                                if !isActive {
                                    Button("出战") {
                                        store.selectActiveHero(hero.id)
                                    }
                                    .buttonStyle(GameButtonStyle(gradient: [AppTheme.emerald, Color.teal], cornerRadius: 9))

                                    Button(isResonating ? "取消共鸣" : "共鸣") {
                                        store.toggleResonanceHero(hero.id)
                                    }
                                    .buttonStyle(GameButtonStyle(gradient: isResonating ? [AppTheme.purple, Color.indigo] : [Color.gray.opacity(0.6), Color.gray.opacity(0.4)], cornerRadius: 9))
                                } else {
                                    Text("出战中")
                                        .font(.system(size: 11, weight: .black))
                                        .foregroundColor(AppTheme.emerald)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(AppTheme.emerald.opacity(0.18))
                                        .cornerRadius(8)
                                }

                                Button("升级 (\(800 + prog.level * 500)金)") {
                                    store.unlockOrUpgradeHero(hero)
                                }
                                .buttonStyle(GameButtonStyle(gradient: [AppTheme.gold, Color.orange], cornerRadius: 9))
                            }
                        }
                    }
                    Spacer()
                }
                .padding(12)
                .background(AppTheme.cardBg)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(isActive ? AppTheme.emerald : (isResonating ? AppTheme.purple : Color.clear), lineWidth: 1.5))
                .padding(.horizontal, 14)
            }
        }
        .padding(.bottom, 22)
    }

    // MARK: - Talent Cards (Gold-drawn, 5★ Merge)

    private var talentsSection: some View {
        VStack(spacing: 14) {
            VStack(spacing: 8) {
                Text("天赋卡片 · 金币永久成长")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.gold)
                Text("除荣耀开局外所有卡片最高升至 5 星，抽到同名自动升星")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.72))

                if let drawn = lastDrawnTalent {
                    Text("刚刚获得：【\(drawn.name)】★ +1")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(AppTheme.emerald)
                }

                Button("抽取天赋卡片 (\(store.nextTalentDrawCost) 金币)") {
                    if let card = store.drawTalentCard() {
                        lastDrawnTalent = card
                    }
                }
                .buttonStyle(GameButtonStyle())
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(AppTheme.cardBg)
            .cornerRadius(18)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(GameCatalog.talentCards) { card in
                    let stars = store.save.talentCardStars[card.id] ?? 0
                    VStack(spacing: 6) {
                        Image(systemName: card.iconName)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(stars > 0 ? (card.isGlory ? AppTheme.gold : AppTheme.cyan) : .white.opacity(0.35))
                        Text(card.name)
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundColor(.white)
                        Text(String(repeating: "★", count: stars) + String(repeating: "☆", count: max(0, card.maxStars - stars)))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(AppTheme.gold)
                        Text(card.description)
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.68))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, minHeight: 118)
                    .background(AppTheme.cardBg)
                    .cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(stars >= card.maxStars ? AppTheme.gold : Color.white.opacity(0.12), lineWidth: 1.2))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 22)
    }

    // MARK: - Artifacts (圣物)

    private var artifactsSection: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("圣物祈愿池")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundColor(.white)
                    Text("祈愿币：\(store.save.wishCoins) · 神话圣物保底 \(store.save.gachaPity.wishArtifactPity)/20")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.72))
                }
                Spacer()
                Button("祈愿 x1") {
                    if let res = store.pullArtifactWish() {
                        artifactPullResult = [res]
                    }
                }
                .buttonStyle(GameButtonStyle(gradient: [AppTheme.purple, Color.pink], cornerRadius: 11))
            }
            .padding(14)
            .background(AppTheme.cardBg)
            .cornerRadius(16)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(GameCatalog.artifactTemplates) { art in
                    let prog = store.save.artifactProgress[art.id] ?? ArtifactProgress(unlocked: false, stars: 0, shards: 0)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: art.iconName)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(prog.unlocked ? art.rarity.color : .gray)
                            Spacer()
                            RarityBadgeView(rarity: art.rarity)
                        }
                        Text(art.name)
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundColor(prog.unlocked ? .white : .white.opacity(0.45))
                        Text(prog.unlocked ? "已激活 \(prog.stars)★ · 碎片 \(prog.shards)" : "未解锁")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(prog.unlocked ? AppTheme.gold : .gray)
                        Text("攻+\(Int(art.atkBonusBase)) · 血+\(Int(art.hpBonusBase)) · 暴+\(String(format: "%.1f", art.critBonusPercent))%")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.72))
                        Text(art.effectDescription)
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.58))
                            .lineLimit(2)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.cardBg)
                    .cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(prog.unlocked ? art.rarity.color.opacity(0.6) : Color.white.opacity(0.08), lineWidth: 1.2))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 22)
    }
}
