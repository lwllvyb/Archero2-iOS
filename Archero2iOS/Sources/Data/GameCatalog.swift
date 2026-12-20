import Foundation

enum GameCatalog {
    // MARK: - Complete Archero 2 Skill Pool (48 Real Skills)

    static let allSkills: [SkillDefinition] = [
        // --- LEGENDARY ---
        SkillDefinition(
            id: "sk_multishot", name: "连射", subtitle: "主武器连发 +1",
            description: "每次主武器攻击额外发射一轮完整弹幕，所有方向箭矢同步倍增。",
            rarity: .legendary, category: .mainWeapon, iconName: "arrow.forward.to.line.compact",
            maxStacks: 2, providers: [.levelUp, .valkyrie, .devil, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_energy_beam", name: "超级激光", subtitle: "蓄力贯穿能量光束",
            description: "蓄力释放强力穿透激光，单次造成 4 段 0.7x 攻击力伤害并附带元素效果（攻速 0.6x）。",
            rarity: .legendary, category: .mainWeapon, iconName: "laser.burst",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_warriors_soul", name: "战神之魂", subtitle: "攻击力 +30%",
            description: "大幅提升全伤害基准攻击力 30%。",
            rarity: .legendary, category: .survival, iconName: "flame.circle.fill",
            maxStacks: 3, providers: [.levelUp, .valkyrie, .devil, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_power_trio", name: "全能三重奏", subtitle: "攻击/攻速/生命全面大涨",
            description: "攻击力 +15%，攻击速度 +20%，最大生命值 +20% 并回复等量生命。",
            rarity: .legendary, category: .survival, iconName: "star.circle.fill",
            maxStacks: 3, providers: [.levelUp, .valkyrie, .devil, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_soul_of_strength", name: "力量之魂", subtitle: "最大生命 +40%",
            description: "最大生命值提升 40% 并立即回复 40% 生命。",
            rarity: .legendary, category: .survival, iconName: "heart.circle.fill",
            maxStacks: 2, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_sacred_protection", name: "圣光庇护", subtitle: "每波抵挡 1 次伤害护盾",
            description: "每波开始（或每 20 秒）获得 1 层圣光护盾，完全抵挡 1 次攻击，最多叠加 4 层。",
            rarity: .legendary, category: .survival, iconName: "shield.lefthalf.filled",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_corrosive_field", name: "腐蚀领域", subtitle: "周围敌人受伤 +35% 并持续掉血",
            description: "在自身周围展开腐蚀光环，每 0.3 秒造成 0.5x 攻击力范围伤害并附加 35% 易伤。",
            rarity: .legendary, category: .circle, iconName: "aqi.high",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_circle_web", name: "旋转球之网", subtitle: "旋转球激光连线切割",
            description: "所有环绕旋转球之间生成高亮激光连网，切割碰触的所有敌人造成持续伤害。",
            rarity: .legendary, category: .circle, iconName: "hexagon.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_beam_strike", name: "飞剑激光", subtitle: "飞剑升级为贯穿激光剑",
            description: "每 2.5 秒召唤激光飞剑发射追踪激光（4段 0.5x 伤害），并让所有飞剑进化为激光打击。",
            rarity: .legendary, category: .strike, iconName: "wand.and.rays",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_sprite_king", name: "精灵王", subtitle: "召唤传说追踪激光精灵王",
            description: "获得最强精灵伙伴「精灵王」，自动发射追踪光束造成多段 0.6x 攻击力伤害。",
            rarity: .legendary, category: .sprite, iconName: "crown.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_super_meteor", name: "超级流星", subtitle: "持续陨石雨 + 巨型冲击波",
            description: "每 3.5 秒自动降下随机元素陨石，所有陨石落地引发大范围 1.25x+1.0x 冲击波。",
            rarity: .legendary, category: .meteor, iconName: "burst.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),

        // --- EPIC ---
        SkillDefinition(
            id: "sk_tracking_eye", name: "追踪之眼", subtitle: "子弹自动追踪锁定（法杖神器）",
            description: "主武器与飞剑获得强力追踪弧线锁定目标，配合斜向箭与法杖清屏效率质变（总伤害 -10%）。",
            rarity: .epic, category: .mainWeapon, iconName: "eye.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_diagonal_arrows", name: "斜向箭", subtitle: "左右斜向各 +1 发子弹",
            description: "每次主武器攻击额外向左右 30° 发射 2 发子弹，与追踪之眼组合可全部命中单目标。",
            rarity: .epic, category: .mainWeapon, iconName: "arrow.up.left.and.arrow.down.right",
            maxStacks: 2, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_energy_ring", name: "能量环", subtitle: "蓄力发射穿透锯齿光环",
            description: "蓄力释放缓慢推进的巨型穿透能量环，最多命中同一目标 8 次（每次 0.7x，攻速 0.6x）。",
            rarity: .epic, category: .mainWeapon, iconName: "circle.circle.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_weapon_enchant", name: "附魔武器", subtitle: "武器悬浮！移动时也能自动攻击",
            description: "主武器脱离双手自动追击敌人，走位躲弹幕不再中断输出（攻击力 -30%，高攻速后反超）。",
            rarity: .epic, category: .mainWeapon, iconName: "sparkles",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_wall_pierce", name: "穿墙箭", subtitle: "无视障碍物穿透射击",
            description: "主武器子弹可以直接穿透场景内的石柱与墙体，自动瞄准无视掩体阻挡。",
            rarity: .epic, category: .mainWeapon, iconName: "square.dashed.inset.filled",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_atk_increase", name: "攻击强化", subtitle: "攻击力 +25%",
            description: "直接提升 25% 基准攻击力。",
            rarity: .epic, category: .survival, iconName: "bolt.fill",
            maxStacks: 3, providers: [.levelUp, .valkyrie, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_soul_swiftness", name: "疾风之魂", subtitle: "攻速 +25%，移速 +25%",
            description: "大幅提升攻击速度与走位机动性。",
            rarity: .epic, category: .survival, iconName: "wind",
            maxStacks: 3, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_giants_strength", name: "巨人之力", subtitle: "攻击 +20%，生命 +25%，体型变大",
            description: "攻击力 +20%，最大生命 +25%，但移动速度略降且碰撞体积增大。",
            rarity: .epic, category: .survival, iconName: "figure.strengthtraining.traditional",
            maxStacks: 2, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_wind_blessing", name: "风之祝福", subtitle: "体型缩小，闪避 +15%，移速 +15%",
            description: "缩小受击判定体积，提升走位容错与闪避率。",
            rarity: .epic, category: .survival, iconName: "tornado",
            maxStacks: 2, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_slow_field", name: "减速领域", subtitle: "周围怪物与敌方弹幕大幅减速",
            description: "展开时空力场，使进入范围的敌人及敌方子弹减速 40%，轻松穿梭弹幕。",
            rarity: .epic, category: .survival, iconName: "snowflake.circle.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_revive", name: "不死复活", subtitle: "阵亡时满血复活 1 次",
            description: "受到致命伤害时立即清空周围弹幕并恢复 100% 生命值。",
            rarity: .epic, category: .survival, iconName: "cross.case.fill",
            maxStacks: 1, providers: [.valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_super_circle", name: "超级旋转球", subtitle: "获得 4 颗高伤环绕光球",
            description: "立即获得 4 颗强力旋转光球，每颗命中造成 1.25x 攻击力伤害。",
            rarity: .epic, category: .circle, iconName: "atom",
            maxStacks: 2, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_beam_circle", name: "激光旋转球", subtitle: "2 颗周期发射激光的旋转球",
            description: "获得 2 颗高能旋转球，碰触造成 1.25x 伤害并定期向附近敌人发射激光。",
            rarity: .epic, category: .circle, iconName: "sun.max.fill",
            maxStacks: 2, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_twin_strike", name: "双重飞剑", subtitle: "所有飞剑召唤数量翻倍",
            description: "使所有飞剑技能每次召唤的飞剑数量变为 2 倍。",
            rarity: .epic, category: .strike, iconName: "chevron.forward.2",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_magic_strike", name: "魔剑附灵", subtitle: "飞剑继承主武器全部元素与爆破",
            description: "飞剑命中敌人时同步触发火焰、冰冻、雷电、剧毒与爆破效果。",
            rarity: .epic, category: .strike, iconName: "wand.and.stars",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_strike_boost", name: "飞剑强化", subtitle: "飞剑伤害 +50%",
            description: "所有飞剑基础伤害大幅提升 50%。",
            rarity: .epic, category: .strike, iconName: "bolt.shield.fill",
            maxStacks: 2, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_laser_sprite", name: "激光精灵", subtitle: "召唤穿透激光伙伴精灵",
            description: "获得激光精灵伙伴，自动发射多段穿透光束。",
            rarity: .epic, category: .sprite, iconName: "sparkle",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_sprite_frenzy", name: "精灵狂热", subtitle: "精灵伤害 +50%，攻速大增",
            description: "大幅强化所有精灵伙伴的输出与射击频率。",
            rarity: .epic, category: .sprite, iconName: "hare.fill",
            maxStacks: 2, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_meteor_pursuit", name: "追击流星", subtitle: "攻击时概率召唤元素陨石",
            description: "每次主武器攻击有 22% 概率在目标头顶降下 1.25x 伤害的随机元素陨石。",
            rarity: .epic, category: .meteor, iconName: "flame.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_chain_meteors", name: "连锁流星", subtitle: "陨石双倍召唤概率",
            description: "触发陨石时有极高概率额外追加第 2 颗陨石轰炸。",
            rarity: .epic, category: .meteor, iconName: "sparkles.rectangle.stack.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_super_blaze", name: "烈焰升华", subtitle: "燃烧伤害 +150%，频率翻倍",
            description: "极大强化火焰灼烧效果，持续点燃高频跳伤。",
            rarity: .epic, category: .element, iconName: "flame.circle",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_super_bolt", name: "雷霆升华", subtitle: "连锁闪电 +50%，跳弹最多 8 目标",
            description: "大幅扩大连锁雷电传导范围与跳跃目标数量。",
            rarity: .epic, category: .element, iconName: "bolt.circle.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_super_freeze", name: "极寒升华", subtitle: "冰冻延长至 2.1s + 碎冰爆发",
            description: "冻结瞬间造成 3x 攻击力伤害，解冻时触发 1x 碎冰冲击。",
            rarity: .epic, category: .element, iconName: "snowflake",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_super_venom", name: "剧毒升华", subtitle: "毒素伤害 +200% + 毒爆触发",
            description: "剧毒持续伤害暴增并有概率触发 4x 毒素爆发。",
            rarity: .epic, category: .element, iconName: "drop.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),

        // --- RARE ---
        SkillDefinition(
            id: "sk_front_arrow", name: "正向箭 +1", subtitle: "正前方额外并行 +1 箭",
            description: "主武器正前方并行发射数量 +1（单箭主武器伤害倍率 -15%，元素不受影响）。",
            rarity: .rare, category: .mainWeapon, iconName: "arrow.up.to.line",
            maxStacks: 2, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_ricochet", name: "弹射箭", subtitle: "子弹在怪物之间自动弹射",
            description: "命中敌人后自动弹射向附近其他敌人（每层 +1 次弹射，弹射伤害 60%）。",
            rarity: .rare, category: .mainWeapon, iconName: "arrow.triangle.branch",
            maxStacks: 2, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_piercing", name: "穿透箭", subtitle: "子弹穿透所有敌人",
            description: "主武器子弹击中敌人后不会消失，继续穿透后排目标。",
            rarity: .rare, category: .mainWeapon, iconName: "arrow.right.circle.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_split_shot", name: "分裂箭", subtitle: "命中后分裂出 3 发小箭",
            description: "前方子弹命中目标后分裂出 3 发散射子箭，均可触发全额元素与爆破。",
            rarity: .rare, category: .mainWeapon, iconName: "arrow.up.and.down.and.arrow.left.and.right",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_charged_arrow", name: "蓄力巨箭", subtitle: "发射 2x 伤害穿透巨箭",
            description: "蓄力射出超大号穿透巨箭造成 2x 伤害，同时可增幅能量环与超级激光（攻速 0.7x）。",
            rarity: .rare, category: .mainWeapon, iconName: "arrow.up.circle.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_swift_arrow", name: "疾风箭", subtitle: "攻速 +100%（单发伤害 -20%）",
            description: "极致攻速流核心，攻击速度翻倍，子弹略微缩小并带轻微散射。",
            rarity: .rare, category: .mainWeapon, iconName: "hare",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_lightwing", name: "光翼箭", subtitle: "概率触发 +100% 光翼暴击伤害",
            description: "主武器箭矢有 32% 概率生出圣光之翼，造成双倍高额伤害。",
            rarity: .rare, category: .mainWeapon, iconName: "bird.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_stand_strong", name: "屹立不倒", subtitle: "站桩连射叠层：最高+45%攻/+150%攻速",
            description: "原地不动持续攻击时，每次射击叠加一层攻击力与攻速增益，移动后重置。",
            rarity: .rare, category: .mainWeapon, iconName: "figure.stand",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_demon_slayer", name: "弑魔者", subtitle: "击杀叠攻击（最高 +50%）",
            description: "每击杀一只怪物获得 3 秒 +10% 攻击力，最高叠加 5 层。",
            rarity: .rare, category: .survival, iconName: "flame",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_fountain_life", name: "生命之泉", subtitle: "生命上限 +15% 并回满血",
            description: "最大生命值提升 15%，且立即恢复至 100% 满状态。",
            rarity: .rare, category: .survival, iconName: "drop.circle.fill",
            maxStacks: 2, providers: [.levelUp, .angel, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_cloudfooted", name: "御风而行", subtitle: "移速大增 + 每3秒风浪击退",
            description: "移动速度 +20%，每 3 秒释放一圈疾风冲击波击退并伤害周围敌人。",
            rarity: .rare, category: .survival, iconName: "cloud.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_blaze", name: "烈焰箭", subtitle: "附带持续灼烧（火焰）",
            description: "攻击附带火焰伤害并点燃目标，3 秒内高频持续掉血。",
            rarity: .rare, category: .element, iconName: "flame.fill",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_bolt", name: "雷电箭", subtitle: "命中触发连锁闪电（雷电）",
            description: "攻击命中后释放电弧，跳跃打击附近最多 4 名敌人。",
            rarity: .rare, category: .element, iconName: "bolt.fill",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_freeze", name: "寒冰箭", subtitle: "冻结怪物 1.5s（冰冻）",
            description: "攻击命中触发冰霜冻结效果，打断怪物行动并造成额外冰伤。",
            rarity: .rare, category: .element, iconName: "snowflake",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_venom", name: "剧毒箭", subtitle: "永久中毒持续掉血（毒素）",
            description: "攻击使敌人陷入永久剧毒状态，每秒造成持续毒伤。",
            rarity: .rare, category: .element, iconName: "ant.fill",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_instant_strike", name: "瞬发飞剑", subtitle: "每 1.5 秒自动召唤飞剑",
            description: "无论移动还是站桩，每 1.5 秒自动凝聚 1 把飞剑射向最近敌人。",
            rarity: .rare, category: .strike, iconName: "arrow.up.right.circle.fill",
            maxStacks: 2, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_blitz_strike", name: "疾风剑阵", subtitle: "每波自动召唤 5 把飞剑",
            description: "每波开始（或限时模式每 10 秒）爆发召唤 5 把追踪飞剑齐射。",
            rarity: .rare, category: .strike, iconName: "rays",
            maxStacks: 2, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_bomb_sprite", name: "炸弹精灵", subtitle: "召唤范围爆炸精灵伙伴",
            description: "获得炸弹精灵，自动向敌群投掷 AoE 爆炸连弹。",
            rarity: .rare, category: .sprite, iconName: "circle.dashed.inset.filled",
            maxStacks: 1, providers: [.levelUp, .valkyrie, .devil]
        ),
        SkillDefinition(
            id: "sk_circle_boost", name: "旋转球增幅", subtitle: "旋转球伤害 +50%",
            description: "所有环绕旋转球伤害提升 50%。",
            rarity: .rare, category: .circle, iconName: "circle.grid.cross.fill",
            maxStacks: 2, providers: [.levelUp, .valkyrie]
        ),
        SkillDefinition(
            id: "sk_invincibility_potion", name: "无敌魔药", subtitle: "场上刷新无敌药水（2.5秒无敌）",
            description: "定期在战场上刷新金色无敌魔药，拾取后获得 2.5 秒绝对无敌。",
            rarity: .rare, category: .meteor, iconName: "flask.fill",
            maxStacks: 1, providers: [.levelUp, .valkyrie]
        ),

        // --- FINE ---
        SkillDefinition(
            id: "sk_warriors_breath", name: "战意吐息", subtitle: "攻击力 +10%",
            description: "稳步提升 10% 攻击力。",
            rarity: .fine, category: .survival, iconName: "plus.circle.fill",
            maxStacks: 5, providers: [.levelUp, .angel, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_fairys_breath", name: "精灵吐息", subtitle: "攻击速度 +12%",
            description: "提升 12% 攻击速度。",
            rarity: .fine, category: .survival, iconName: "gauge.with.needle.fill",
            maxStacks: 5, providers: [.levelUp, .angel, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_breath_wind", name: "微风吐息", subtitle: "移动速度 +12%",
            description: "提升 12% 移动速度，走位更丝滑。",
            rarity: .fine, category: .survival, iconName: "wind",
            maxStacks: 4, providers: [.levelUp, .angel, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_restore_hp", name: "天使治愈", subtitle: "立即恢复 40% 最大生命",
            description: "天使祝福回复大量当前生命值。",
            rarity: .fine, category: .survival, iconName: "heart.fill",
            maxStacks: 99, providers: [.angel, .luckyWheel]
        ),
        SkillDefinition(
            id: "sk_bounce_wall", name: "墙壁反弹", subtitle: "子弹撞墙反弹 +1 次",
            description: "子弹击中边界或障碍物后反弹继续攻击敌人。",
            rarity: .fine, category: .mainWeapon, iconName: "arrow.uturn.backward.circle.fill",
            maxStacks: 2, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_rear_arrow", name: "背向箭", subtitle: "背后额外发射 1 支箭",
            description: "同时向身后方向发射 1 支箭矢，配合追踪之眼收益极高。",
            rarity: .fine, category: .mainWeapon, iconName: "arrow.down.circle.fill",
            maxStacks: 2, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_boss_slayer", name: "首领克星", subtitle: "对 Boss 伤害 +25%，战前回满血",
            description: "对所有 Boss 伤害提升 25%，每次遭遇 Boss 自动回复满血。",
            rarity: .fine, category: .mainWeapon, iconName: "scope",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_long_range", name: "远程狙击", subtitle: "距离越远伤害越高（最高 +40%）",
            description: "主武器飞行距离越远伤害越高，最高增伤 40%。",
            rarity: .fine, category: .mainWeapon, iconName: "viewfinder",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_ice_circle", name: "寒冰旋转球", subtitle: "2 颗冰霜环绕球（附带冰冻）",
            description: "获得 2 颗环绕冰球，碰触敌人造成 1.25x 伤害并冻结目标。",
            rarity: .fine, category: .circle, iconName: "snowflake.circle",
            maxStacks: 2, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_fire_circle", name: "烈焰旋转球", subtitle: "2 颗火焰环绕球（附带灼烧）",
            description: "获得 2 颗环绕火球，碰触敌人造成 1.25x 伤害并点燃。",
            rarity: .fine, category: .circle, iconName: "flame.circle",
            maxStacks: 2, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_vampiric_circle", name: "吸血旋转球", subtitle: "2 颗吸血光球（命中回血 2%）",
            description: "获得 2 颗猩红光球，每次命中回复 2% 最大生命值。",
            rarity: .fine, category: .circle, iconName: "heart.circle",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_assault_strike", name: "突袭飞剑", subtitle: "攻击时概率召唤飞剑",
            description: "主武器攻击时有 30% 概率伴随发射追踪飞剑。",
            rarity: .fine, category: .strike, iconName: "paperplane.fill",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_pursuit_strike", name: "追魂飞剑", subtitle: "击杀怪物时召唤飞剑",
            description: "每次击败敌人立即召唤 1 把飞剑追击下一个目标。",
            rarity: .fine, category: .strike, iconName: "location.north.fill",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_flame_sprite", name: "烈焰精灵", subtitle: "召唤火焰精灵伙伴",
            description: "自动发射附带灼烧的火球攻击敌人。",
            rarity: .fine, category: .sprite, iconName: "flame",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_ice_sprite", name: "冰刺精灵", subtitle: "召唤寒冰精灵伙伴",
            description: "自动发射冰刺攻击并冻结目标。",
            rarity: .fine, category: .sprite, iconName: "snowflake",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_lightning_sprite", name: "雷电精灵", subtitle: "召唤闪电精灵伙伴",
            description: "自动发射连锁雷球打击敌群。",
            rarity: .fine, category: .sprite, iconName: "bolt",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_demonslayer_meteor", name: "屠魔流星", subtitle: "击杀怪物降下元素陨石",
            description: "每击杀敌人有概率在其位置召唤随机元素陨石轰炸。",
            rarity: .fine, category: .meteor, iconName: "star.fill",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_fiery_path", name: "烈焰足迹", subtitle: "移动留下燃烧火焰路径",
            description: "走位经过的地面留下持续烈焰，灼烧追击的近战怪物。",
            rarity: .fine, category: .element, iconName: "shoeprints.fill",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_frenzy_potion", name: "狂暴魔药", subtitle: "拾取药水攻速 +50% 且暴击大涨",
            description: "定期在战场刷新狂暴魔药，拾取后 5 秒内进入狂暴输出状态。",
            rarity: .fine, category: .meteor, iconName: "bolt.heart.fill",
            maxStacks: 1, providers: [.levelUp]
        ),
        SkillDefinition(
            id: "sk_demon_recovery", name: "噬魂回复", subtitle: "击杀概率回复 5% 生命",
            description: "击败怪物时有 18% 概率回复 5% 最大生命值。",
            rarity: .fine, category: .survival, iconName: "leaf.fill",
            maxStacks: 1, providers: [.levelUp, .angel]
        )
    ]

    static func skill(for id: String) -> SkillDefinition {
        allSkills.first(where: { $0.id == id }) ?? allSkills[0]
    }

    // MARK: - Equipment Templates (6 Sets × 6 Slots = 36 Pieces)

    static let equipmentTemplates: [EquipmentTemplate] = {
        var list: [EquipmentTemplate] = []
        let specs: [(GearSetType, String, String, String, String, String, String)] = [
            (.echo, "光束法杖", "回响护符", "回响之戒", "谜语者法袍", "回响头冠", "回响长靴"),
            (.oracle, "神谕长枪 [S]", "神谕护符 [S]", "神谕之戒 [S]", "神谕圣甲 [S]", "神谕皇冠 [S]", "神谕战靴 [S]"),
            (.destruction, "英雄长弓", "毁灭护符", "毁灭之戒", "幽冥战甲", "毁灭战盔", "毁灭战靴"),
            (.dragoon, "龙骑士弩 [S]", "龙骑护符 [S]", "龙骑之戒 [S]", "龙鳞胸甲 [S]", "龙骑头盔 [S]", "龙骑战靴 [S]"),
            (.decisiveness, "灵巧拳套", "决断护符", "决断之戒", "灵巧术衣", "决断护额", "决断疾靴"),
            (.griffin, "狮鹫利爪 [S]", "狮鹫护符 [S]", "狮鹫之戒 [S]", "狮鹫重甲 [S]", "狮鹫羽盔 [S]", "狮鹫战靴 [S]")
        ]

        for spec in specs {
            let set = spec.0
            let names: [(GearSlot, String, Double)] = [
                (.weapon, spec.1, 145),
                (.amulet, spec.2, 72),
                (.ring, spec.3, 68),
                (.armor, spec.4, 580),
                (.helmet, spec.5, 360),
                (.boots, spec.6, 320)
            ]
            for (slot, name, base) in names {
                let epicDesc: String
                let legDesc: String
                let mythicDesc: String?
                switch set {
                case .echo, .oracle:
                    epicDesc = slot == .weapon ? "穿透光束连击：连续命中叠加连击层数" : "连击达到 10 层时攻击速度 +12%"
                    legDesc = slot == .armor ? "受击触发 3 秒护盾（高容错）" : "每 5 连击暴击率 +2%，最高 +24%"
                    mythicDesc = set.isSTier ? "神谕觉醒：连击光束额外触发斜向折射与 +25% 伤害" : nil
                case .destruction, .dragoon:
                    epicDesc = slot == .weapon ? "爆破箭矢：命中产生范围爆炸造成 60% 溅射伤害" : "爆炸与陨石范围伤害 +18%"
                    legDesc = slot == .weapon ? "每 4 次攻击发射强化龙息爆破箭" : "暴击时有概率召唤火焰陨石"
                    mythicDesc = set.isSTier ? "龙骑觉醒：主武器爆炸伤害翻倍且无视部分防御" : nil
                case .decisiveness, .griffin:
                    epicDesc = slot == .weapon ? "近战疾风：极高攻速与 +15% 暴击率" : "近距离作战暴击伤害 +35%"
                    legDesc = slot == .boots ? "移动时回复护盾并提升 12% 移速" : "旋转球与近战攻击暴击回复生命"
                    mythicDesc = set.isSTier ? "狮鹫觉醒：必定触发超高倍率近战暴击风暴" : nil
                }
                list.append(EquipmentTemplate(
                    id: "eq_\(set.rawValue)_\(slot.rawValue)",
                    name: name,
                    slot: slot,
                    setType: set,
                    baseStat: base,
                    epicPassive: epicDesc,
                    legendaryPassive: legDesc,
                    mythicPassive: mythicDesc
                ))
            }
        }
        return list
    }()

    static func equipmentTemplate(for id: String) -> EquipmentTemplate {
        equipmentTemplates.first(where: { $0.id == id }) ?? equipmentTemplates[0]
    }

    // MARK: - Complete Rune Catalog (Enhancement / Ability / Blessing / Etched)

    static let runeTemplates: [RuneTemplate] = [
        // Enhancement (4 slots)
        RuneTemplate(id: "rn_enh_sharp_arrow", name: "锋锐之箭", category: .enhancement, affinity: .mainWeapon, baseATK: 45, baseHP: 0, effectSummary: "主武器伤害 +12%", epicBonusDescription: "史诗：主武器暴击伤害 +20%", iconName: "arrow.up.right"),
        RuneTemplate(id: "rn_enh_sawblade_circle", name: "锯齿光球", category: .enhancement, affinity: .circle, baseATK: 40, baseHP: 60, effectSummary: "旋转球伤害 +18%", epicBonusDescription: "史诗：旋转球转速提升 25%", iconName: "atom"),
        RuneTemplate(id: "rn_enh_strike_edge", name: "剑刃强化", category: .enhancement, affinity: .strike, baseATK: 44, baseHP: 0, effectSummary: "飞剑伤害 +18%", epicBonusDescription: "史诗：飞剑自带穿透效果", iconName: "wand.and.rays"),
        RuneTemplate(id: "rn_enh_meteor_core", name: "陨石核心", category: .enhancement, affinity: .meteor, baseATK: 42, baseHP: 40, effectSummary: "陨石伤害 +20%", epicBonusDescription: "史诗：陨石爆炸半径扩大", iconName: "burst.fill"),
        RuneTemplate(id: "rn_enh_sprite_bond", name: "精灵契约", category: .enhancement, affinity: .sprite, baseATK: 38, baseHP: 80, effectSummary: "精灵伤害 +20%", epicBonusDescription: "史诗：精灵攻速 +20%", iconName: "sparkle"),
        RuneTemplate(id: "rn_enh_element_seal", name: "元素圣印", category: .enhancement, affinity: .element, baseATK: 44, baseHP: 40, effectSummary: "全元素伤害 +22%", epicBonusDescription: "史诗：元素异常可暴击", iconName: "flame.fill"),

        // Ability (4 slots)
        RuneTemplate(id: "rn_abi_arrow_rain", name: "箭雨齐发", category: .ability, affinity: .mainWeapon, baseATK: 35, baseHP: 120, effectSummary: "开局攻击速度 +10%", epicBonusDescription: "史诗：每 5 次攻击额外发射光羽箭", iconName: "arrow.down.forward.and.arrow.up.backward"),
        RuneTemplate(id: "rn_abi_frost_orb", name: "霜冻符球", category: .ability, affinity: .circle, baseATK: 25, baseHP: 150, effectSummary: "自带 1 颗寒冰旋转球入场", epicBonusDescription: "史诗：入场携带 2 颗旋转球", iconName: "snowflake.circle.fill"),
        RuneTemplate(id: "rn_abi_sword_summon", name: "御剑术", category: .ability, affinity: .strike, baseATK: 36, baseHP: 100, effectSummary: "开局自带每 3 秒召唤飞剑", epicBonusDescription: "史诗：间隔缩短至 2 秒", iconName: "paperplane.fill"),
        RuneTemplate(id: "rn_abi_sprite_ally", name: "伙伴召唤", category: .ability, affinity: .sprite, baseATK: 30, baseHP: 130, effectSummary: "开局自带火焰精灵出战", epicBonusDescription: "史诗：额外附带雷电精灵", iconName: "hare.fill"),
        RuneTemplate(id: "rn_abi_meteor_shower", name: "星陨术", category: .ability, affinity: .meteor, baseATK: 34, baseHP: 110, effectSummary: "受击或击杀概率触发陨石", epicBonusDescription: "史诗：每 6 秒自动降下陨石", iconName: "star.fill"),
        RuneTemplate(id: "rn_abi_frost_bolt", name: "雷冰双印", category: .ability, affinity: .element, baseATK: 35, baseHP: 110, effectSummary: "开局主武器附带雷电传导", epicBonusDescription: "史诗：额外附带寒冰减速", iconName: "bolt.circle.fill"),

        // Blessing (2 slots)
        RuneTemplate(id: "rn_bls_revive", name: "复活祝福", category: .blessing, affinity: .survival, baseATK: 20, baseHP: 240, effectSummary: "阵亡时 50% 概率满血复活", epicBonusDescription: "史诗：100% 必定满血复活 1 次！", iconName: "cross.case.fill"),
        RuneTemplate(id: "rn_bls_rabbit_foot", name: "幸运兔脚", category: .blessing, affinity: nil, baseATK: 35, baseHP: 160, effectSummary: "大幅提高局内高品质技能概率", epicBonusDescription: "史诗：史诗/传说技能出现率翻倍", iconName: "sparkles"),
        RuneTemplate(id: "rn_bls_lucky_shadow", name: "幸运之影", category: .blessing, affinity: .survival, baseATK: 30, baseHP: 180, effectSummary: "闪避 +10%，暴击 +8%", epicBonusDescription: "史诗：闪避后短暂无敌并提升攻速", iconName: "wind"),
        RuneTemplate(id: "rn_bls_guardian", name: "坚盾守护", category: .blessing, affinity: .survival, baseATK: 15, baseHP: 300, effectSummary: "受到的所有伤害降低 12%", epicBonusDescription: "史诗：开局自带 1 层圣光护盾", iconName: "shield.fill"),
        RuneTemplate(id: "rn_bls_devil_pact", name: "恶魔之约", category: .blessing, affinity: nil, baseATK: 50, baseHP: 120, effectSummary: "击败 Boss 必定出现小恶魔", epicBonusDescription: "史诗：小恶魔血量代价减半", iconName: "flame.circle.fill"),

        // Etched Runes (3 center slots)
        RuneTemplate(id: "rn_etc_echo_arrow", name: "交响之箭", category: .etched, affinity: .mainWeapon, baseATK: 85, baseHP: 280, effectSummary: "主武器技能概率大增 + 连击增伤", epicBonusDescription: "史诗：追踪/斜向/连射出现率大幅提升，主武器 +18% 伤害", iconName: "music.note"),
        RuneTemplate(id: "rn_etc_strike_split", name: "飞剑分裂", category: .etched, affinity: .strike, baseATK: 80, baseHP: 280, effectSummary: "飞剑技能概率大增 + 命中分裂", epicBonusDescription: "史诗：飞剑命中后分裂出 2 把微型飞剑", iconName: "arrow.triangle.branch"),
        RuneTemplate(id: "rn_etc_pulsing_orb", name: "呼吸光球", category: .etched, affinity: .circle, baseATK: 80, baseHP: 300, effectSummary: "旋转球技能概率大增 + 脉冲扩缩", epicBonusDescription: "史诗：旋转球周期性外扩横扫全场并 +25% 伤害", iconName: "circle.circle.fill"),
        RuneTemplate(id: "rn_etc_meteor_split", name: "流星分裂", category: .etched, affinity: .meteor, baseATK: 82, baseHP: 280, effectSummary: "流星技能概率大增 + 二次落石", epicBonusDescription: "史诗：陨石落地额外炸出 2 颗小陨石", iconName: "burst.fill"),
        RuneTemplate(id: "rn_etc_sprite_awe", name: "精灵威慑", category: .etched, affinity: .sprite, baseATK: 80, baseHP: 280, effectSummary: "精灵技能概率大增 + 易伤标记", epicBonusDescription: "史诗：精灵攻击使目标受到全伤害 +15%", iconName: "crown.fill"),
        RuneTemplate(id: "rn_etc_element_domain", name: "元素领域", category: .etched, affinity: .element, baseATK: 85, baseHP: 280, effectSummary: "元素技能概率大增 + 周期元素爆发", epicBonusDescription: "史诗：每 5 秒对附近敌人施加随机元素爆发", iconName: "aqi.high")
    ]

    static func runeTemplate(for id: String) -> RuneTemplate {
        runeTemplates.first(where: { $0.id == id }) ?? runeTemplates[0]
    }

    // MARK: - Heroes (8 Playable Characters + Resonance)

    static let heroTemplates: [HeroTemplate] = [
        HeroTemplate(
            id: "hero_alex", name: "亚历克斯", title: "苍穹游侠", rarity: .rare,
            baseATK: 160, baseHP: 850, unlockCostGems: 0, shardsToUnlock: 0,
            passiveName: "精准箭术", passiveDescription: "开局暴击率 +8%，红心回复效果 +15%",
            primaryColorHex: "#38BDF8", secondaryColorHex: "#1E3A8A", iconName: "figure.archery"
        ),
        HeroTemplate(
            id: "hero_nyanja", name: "忍者猫", title: "疾风影刃", rarity: .rare,
            baseATK: 190, baseHP: 900, unlockCostGems: 600, shardsToUnlock: 20,
            passiveName: "云影步", passiveDescription: "移动速度 +14%，攻击时有概率召唤风刃追击",
            primaryColorHex: "#34D399", secondaryColorHex: "#064E3B", iconName: "cat.fill"
        ),
        HeroTemplate(
            id: "hero_rolla", name: "罗拉", title: "极寒冰女", rarity: .epic,
            baseATK: 230, baseHP: 1050, unlockCostGems: 1200, shardsToUnlock: 30,
            passiveName: "永冬领域", passiveDescription: "所有攻击自带冰冻概率，对冻结敌人伤害 +25%",
            primaryColorHex: "#67E8F9", secondaryColorHex: "#0E7490", iconName: "snowflake"
        ),
        HeroTemplate(
            id: "hero_cleo", name: "克莉奥", title: "炽焰女巫", rarity: .epic,
            baseATK: 245, baseHP: 1000, unlockCostGems: 1200, shardsToUnlock: 30,
            passiveName: "太阳神炎", passiveDescription: "攻击自动点燃目标，火焰持续伤害提升 60%",
            primaryColorHex: "#FB923C", secondaryColorHex: "#9A3412", iconName: "flame.fill"
        ),
        HeroTemplate(
            id: "hero_dracoola", name: "德古拉", title: "猩红伯爵", rarity: .legendary,
            baseATK: 290, baseHP: 1220, unlockCostGems: 2000, shardsToUnlock: 40,
            passiveName: "血魔汲取", passiveDescription: "每次暴击回复 2.5% 最大生命，血量越低攻速越快",
            primaryColorHex: "#F43F5E", secondaryColorHex: "#881337", iconName: "drop.fill"
        ),
        HeroTemplate(
            id: "hero_thor", name: "托尔", title: "雷霆战神", rarity: .legendary,
            baseATK: 315, baseHP: 1280, unlockCostGems: 2400, shardsToUnlock: 45,
            passiveName: "雷神之锤", passiveDescription: "主武器附带高频连锁闪电，暴击触发全屏落雷",
            primaryColorHex: "#818CF8", secondaryColorHex: "#312E81", iconName: "bolt.fill"
        ),
        HeroTemplate(
            id: "hero_seraph", name: "塞拉菲", title: "六翼炽天使", rarity: .legendary,
            baseATK: 300, baseHP: 1380, unlockCostGems: 2400, shardsToUnlock: 45,
            passiveName: "圣域恩典", passiveDescription: "每波开始自带圣光护盾，女武神与天使出现率提升",
            primaryColorHex: "#FDE047", secondaryColorHex: "#854D0E", iconName: "sun.max.fill"
        ),
        HeroTemplate(
            id: "hero_wukong", name: "孙悟空", title: "斗战胜佛", rarity: .mythic,
            baseATK: 380, baseHP: 1550, unlockCostGems: 3600, shardsToUnlock: 60,
            passiveName: "齐天如意", passiveDescription: "暴击率 +15%、暴击伤害 +40%，攻击召唤分身飞剑齐袭",
            primaryColorHex: "#F59E0B", secondaryColorHex: "#7C2D12", iconName: "crown.fill"
        )
    ]

    static func heroTemplate(for id: String) -> HeroTemplate {
        heroTemplates.first(where: { $0.id == id }) ?? heroTemplates[0]
    }

    // MARK: - Talent Cards (Gold-drawn, 5-Star Cap + Glory Talent)

    static let talentCards: [TalentCardTemplate] = [
        TalentCardTemplate(id: "tl_glory", name: "荣耀开局", description: "进入战斗时直接赠送 1 次免费技能选择", iconName: "crown.fill", isGlory: true, maxStars: 1, statPerStar: 1),
        TalentCardTemplate(id: "tl_power", name: "力量觉醒", description: "永久提升基础攻击力 (+35 / 星)", iconName: "bolt.fill", isGlory: false, maxStars: 5, statPerStar: 35),
        TalentCardTemplate(id: "tl_vitality", name: "生命源泉", description: "永久提升基础最大生命 (+180 / 星)", iconName: "heart.fill", isGlory: false, maxStars: 5, statPerStar: 180),
        TalentCardTemplate(id: "tl_agility", name: "疾风迅捷", description: "永久提升攻击速度 (+4% / 星)", iconName: "gauge.with.needle.fill", isGlory: false, maxStars: 5, statPerStar: 0.04),
        TalentCardTemplate(id: "tl_swift", name: "灵动步伐", description: "永久提升移动速度 (+4% / 星)", iconName: "figure.run", isGlory: false, maxStars: 5, statPerStar: 0.04),
        TalentCardTemplate(id: "tl_crit", name: "致命洞察", description: "永久提升暴击率 (+2.5% / 星)", iconName: "scope", isGlory: false, maxStars: 5, statPerStar: 0.025),
        TalentCardTemplate(id: "tl_iron", name: "钢铁意志", description: "永久减少所受伤害 (+2.5% / 星)", iconName: "shield.fill", isGlory: false, maxStars: 5, statPerStar: 0.025),
        TalentCardTemplate(id: "tl_dodge", name: "影步闪避", description: "永久提升闪避几率 (+2% / 星)", iconName: "wind", isGlory: false, maxStars: 5, statPerStar: 0.02),
        TalentCardTemplate(id: "tl_greed", name: "财富祝福", description: "战斗与扫荡金币获取 (+10% / 星)", iconName: "bitcoinsign.circle.fill", isGlory: false, maxStars: 5, statPerStar: 0.10)
    ]

    // MARK: - Artifacts (圣物)

    static let artifactTemplates: [ArtifactTemplate] = [
        ArtifactTemplate(id: "art_feather", name: "风灵之羽", rarity: .rare, atkBonusBase: 40, hpBonusBase: 140, critBonusPercent: 1.0, effectDescription: "全局攻速与移速微幅提升", iconName: "leaf.fill"),
        ArtifactTemplate(id: "art_chalice", name: "生命圣杯", rarity: .rare, atkBonusBase: 30, hpBonusBase: 260, critBonusPercent: 0.5, effectDescription: "红心回复效果增强", iconName: "cup.and.saucer.fill"),
        ArtifactTemplate(id: "art_compass", name: "星辰罗盘", rarity: .epic, atkBonusBase: 85, hpBonusBase: 280, critBonusPercent: 2.0, effectDescription: "提升幸运值与暴击触发", iconName: "safari.fill"),
        ArtifactTemplate(id: "art_lantern", name: "幽魂提灯", rarity: .epic, atkBonusBase: 95, hpBonusBase: 240, critBonusPercent: 2.2, effectDescription: "对 Boss 额外增伤 6%", iconName: "lamp.desk.fill"),
        ArtifactTemplate(id: "art_mirror", name: "月神魔镜", rarity: .epic, atkBonusBase: 75, hpBonusBase: 360, critBonusPercent: 1.8, effectDescription: "提高闪避与弹幕容错", iconName: "moon.stars.fill"),
        ArtifactTemplate(id: "art_hourglass", name: "时光沙漏", rarity: .legendary, atkBonusBase: 165, hpBonusBase: 540, critBonusPercent: 3.5, effectDescription: "副手飞剑/陨石冷却缩减", iconName: "hourglass"),
        ArtifactTemplate(id: "art_crown", name: "黄金狮王冠", rarity: .legendary, atkBonusBase: 195, hpBonusBase: 600, critBonusPercent: 4.0, effectDescription: "全攻击与暴伤大幅提升", iconName: "crown.fill"),
        ArtifactTemplate(id: "art_harp", name: "天使竖琴", rarity: .legendary, atkBonusBase: 150, hpBonusBase: 750, critBonusPercent: 3.0, effectDescription: "每波自动恢复少量生命", iconName: "music.quarternote.3"),
        ArtifactTemplate(id: "art_aegis", name: "神谕圣盾", rarity: .mythic, atkBonusBase: 310, hpBonusBase: 1200, critBonusPercent: 5.5, effectDescription: "神话圣物：大幅增强全属性与护盾", iconName: "shield.checkered"),
        ArtifactTemplate(id: "art_dragon_heart", name: "太古龙心", rarity: .mythic, atkBonusBase: 360, hpBonusBase: 1050, critBonusPercent: 6.5, effectDescription: "神话圣物：极限暴击与爆发增伤", iconName: "flame.circle.fill")
    ]

    static func artifactTemplate(for id: String) -> ArtifactTemplate {
        artifactTemplates.first(where: { $0.id == id }) ?? artifactTemplates[0]
    }

    // MARK: - 20 Campaign Chapters across 4 Acts (All 3 Archero 2 Chapter Formats)

    static let chapters: [ChapterDefinition] = [
        // Act I · 失落大陆 (1–5)
        ChapterDefinition(id: 1, name: "第1章 · 翡翠遗迹", subtitle: "经典闯关 · 初试弓弦", format: .classic50, totalWaves: 20, durationSeconds: 0, recommendedPower: 900, themeColorHex: "#10B981", floorColorHex: "#15251E", bossArchetype: .bossTroll, requiredTowerFloor: 1, goldReward: 2400, gemReward: 120),
        ChapterDefinition(id: 2, name: "第2章 · 幽暗墓地", subtitle: "单图防守 · 亡灵潮汐", format: .defense50, totalWaves: 25, durationSeconds: 0, recommendedPower: 1600, themeColorHex: "#8B5CF6", floorColorHex: "#1C1829", bossArchetype: .bossNecromancer, requiredTowerFloor: 1, goldReward: 3600, gemReward: 150),
        ChapterDefinition(id: 3, name: "第3章 · 炽焰峡谷", subtitle: "限时生存 · 3分钟死守", format: .timedSurvival, totalWaves: 30, durationSeconds: 180, recommendedPower: 2600, themeColorHex: "#F97316", floorColorHex: "#291814", bossArchetype: .bossInferno, requiredTowerFloor: 1, goldReward: 4800, gemReward: 180),
        ChapterDefinition(id: 4, name: "第4章 · 霜雪神殿", subtitle: "50波史诗闯关 · 冰河护城", format: .classic50, totalWaves: 50, durationSeconds: 0, recommendedPower: 4200, themeColorHex: "#38BDF8", floorColorHex: "#14222D", bossArchetype: .bossFrostWyrm, requiredTowerFloor: 5, goldReward: 6800, gemReward: 220),
        ChapterDefinition(id: 5, name: "第5章 · 虚空圣域", subtitle: "50波单图防守 · 弹幕狂潮", format: .defense50, totalWaves: 50, durationSeconds: 0, recommendedPower: 6500, themeColorHex: "#EC4899", floorColorHex: "#241426", bossArchetype: .bossVoidAngel, requiredTowerFloor: 10, goldReward: 9500, gemReward: 260),

        // Act II · 元素裂谷 (6–10)
        ChapterDefinition(id: 6, name: "第6章 · 龙息焦土", subtitle: "6分钟极限生存 · 熔岩河道", format: .timedSurvival, totalWaves: 50, durationSeconds: 360, recommendedPower: 9800, themeColorHex: "#EF4444", floorColorHex: "#2A1517", bossArchetype: .bossInferno, requiredTowerFloor: 15, goldReward: 13000, gemReward: 300),
        ChapterDefinition(id: 7, name: "第7章 · 失落神谕城", subtitle: "50波史诗闯关 · 诸神试炼", format: .classic50, totalWaves: 50, durationSeconds: 0, recommendedPower: 14500, themeColorHex: "#06B6D4", floorColorHex: "#122429", bossArchetype: .bossNecromancer, requiredTowerFloor: 20, goldReward: 18000, gemReward: 360),
        ChapterDefinition(id: 8, name: "第8章 · 永冻深渊", subtitle: "50波单图防守 · 冰龙巢穴", format: .defense50, totalWaves: 50, durationSeconds: 0, recommendedPower: 22000, themeColorHex: "#60A5FA", floorColorHex: "#131D2E", bossArchetype: .bossFrostWyrm, requiredTowerFloor: 25, goldReward: 25000, gemReward: 420),
        ChapterDefinition(id: 9, name: "第9章 · 混沌裂隙", subtitle: "6分钟极限生存 · 裂隙领主", format: .timedSurvival, totalWaves: 50, durationSeconds: 360, recommendedPower: 32000, themeColorHex: "#A855F7", floorColorHex: "#1E142D", bossArchetype: .bossVoidAngel, requiredTowerFloor: 30, goldReward: 34000, gemReward: 500),
        ChapterDefinition(id: 10, name: "第10章 · 苍穹王座", subtitle: "50波史诗闯关 · 圣殿决战", format: .classic50, totalWaves: 50, durationSeconds: 0, recommendedPower: 48000, themeColorHex: "#F59E0B", floorColorHex: "#261E12", bossArchetype: .bossVoidAngel, requiredTowerFloor: 35, goldReward: 50000, gemReward: 650),

        // Act III · 秘境奇谭 (11–15)
        ChapterDefinition(id: 11, name: "第11章 · 沉没亚特兰蒂斯", subtitle: "50波闯关 · 潮汐孤岛与护城河", format: .classic50, totalWaves: 50, durationSeconds: 0, recommendedPower: 68000, themeColorHex: "#0EA5E9", floorColorHex: "#0D202F", bossArchetype: .bossHydra, requiredTowerFloor: 40, goldReward: 66000, gemReward: 720),
        ChapterDefinition(id: 12, name: "第12章 · 迷雾竹林", subtitle: "50波防守 · 幽林石墙与伏击桶", format: .defense50, totalWaves: 50, durationSeconds: 0, recommendedPower: 92000, themeColorHex: "#22C55E", floorColorHex: "#10241A", bossArchetype: .bossTroll, requiredTowerFloor: 45, goldReward: 84000, gemReward: 800),
        ChapterDefinition(id: 13, name: "第13章 · 雷霆高原", subtitle: "4分钟生存 · 雷石矩阵与地刺", format: .timedSurvival, totalWaves: 50, durationSeconds: 240, recommendedPower: 125000, themeColorHex: "#6366F1", floorColorHex: "#15172E", bossArchetype: .bossStormTitan, requiredTowerFloor: 50, goldReward: 105000, gemReward: 900),
        ChapterDefinition(id: 14, name: "第14章 · 剧毒沼泽", subtitle: "50波闯关 · 毒水泽国与独木桥", format: .classic50, totalWaves: 50, durationSeconds: 0, recommendedPower: 168000, themeColorHex: "#84CC16", floorColorHex: "#182414", bossArchetype: .bossHydra, requiredTowerFloor: 55, goldReward: 132000, gemReward: 1000),
        ChapterDefinition(id: 15, name: "第15章 · 猩红古堡", subtitle: "50波防守 · 城堡高墙与血池", format: .defense50, totalWaves: 50, durationSeconds: 0, recommendedPower: 220000, themeColorHex: "#E11D48", floorColorHex: "#28121B", bossArchetype: .bossCrimsonLord, requiredTowerFloor: 60, goldReward: 165000, gemReward: 1150),

        // Act IV · 诸神黄昏 (16–20)
        ChapterDefinition(id: 16, name: "第16章 · 发条密库", subtitle: "50波闯关 · 机关回廊与爆裂桶", format: .classic50, totalWaves: 50, durationSeconds: 0, recommendedPower: 290000, themeColorHex: "#D97706", floorColorHex: "#241D13", bossArchetype: .bossStormTitan, requiredTowerFloor: 65, goldReward: 210000, gemReward: 1300),
        ChapterDefinition(id: 17, name: "第17章 · 水晶矿洞", subtitle: "5分钟生存 · 折射掩体与地下河", format: .timedSurvival, totalWaves: 50, durationSeconds: 300, recommendedPower: 380000, themeColorHex: "#2DD4BF", floorColorHex: "#102626", bossArchetype: .bossFrostWyrm, requiredTowerFloor: 70, goldReward: 265000, gemReward: 1500),
        ChapterDefinition(id: 18, name: "第18章 · 血月庄园", subtitle: "50波防守 · 迷宫石墙与连环陷阱", format: .defense50, totalWaves: 50, durationSeconds: 0, recommendedPower: 500000, themeColorHex: "#FB7185", floorColorHex: "#29131C", bossArchetype: .bossCrimsonLord, requiredTowerFloor: 75, goldReward: 340000, gemReward: 1750),
        ChapterDefinition(id: 19, name: "第19章 · 星海裂隙", subtitle: "6分钟极限生存 · 浮空星岛", format: .timedSurvival, totalWaves: 50, durationSeconds: 360, recommendedPower: 660000, themeColorHex: "#C084FC", floorColorHex: "#1B132B", bossArchetype: .bossVoidAngel, requiredTowerFloor: 80, goldReward: 430000, gemReward: 2000),
        ChapterDefinition(id: 20, name: "第20章 · 永恒神座", subtitle: "50波终极史诗 · 全地形决战", format: .classic50, totalWaves: 50, durationSeconds: 0, recommendedPower: 880000, themeColorHex: "#FACC15", floorColorHex: "#262010", bossArchetype: .bossCrimsonLord, requiredTowerFloor: 90, goldReward: 600000, gemReward: 3000)
    ]

    static func chapter(for id: Int) -> ChapterDefinition {
        chapters.first(where: { $0.id == id }) ?? chapters[0]
    }

    static func actTitle(forChapterId id: Int) -> String {
        switch id {
        case 1...5: return "第一幕 · 失落大陆"
        case 6...10: return "第二幕 · 元素裂谷"
        case 11...15: return "第三幕 · 秘境奇谭"
        default: return "第四幕 · 诸神黄昏"
        }
    }

    static func terrainTags(forChapterId id: Int) -> [String] {
        switch id {
        case 1: return ["巨石", "石墙", "爆裂桶"]
        case 2: return ["围墙", "地刺", "石柱"]
        case 3, 6: return ["熔岩河", "巨石", "爆裂桶"]
        case 4, 8, 17: return ["冰河水域", "围墙", "石柱"]
        case 11, 14: return ["护城河", "水域孤岛", "石桥"]
        case 12, 16: return ["迷宫围墙", "爆裂桶", "地刺"]
        case 13, 15, 18: return ["城墙堡垒", "地刺陷阱", "水域"]
        default: return ["全随机地形", "水域", "围墙", "爆裂桶"]
        }
    }

    static let skyTowerModifiers: [String] = [
        "无红心掉落 · 走位求生",
        "怪物移速 +20% · 疾风突袭",
        "敌方弹幕加速 +20%",
        "每层必现女武神赐福",
        "暴击伤害 +35% · 极速爆发"
    ]

    static func defaultDailyTasks() -> [DailyTaskItem] {
        [
            DailyTaskItem(id: "dt_battle", title: "参与 1 场任意模式战斗", targetCount: 1, currentCount: 0, rewardGold: 3000, rewardGems: 80, claimed: false),
            DailyTaskItem(id: "dt_kills", title: "累计击败 30 名怪物", targetCount: 30, currentCount: 0, rewardGold: 4500, rewardGems: 100, claimed: false),
            DailyTaskItem(id: "dt_upgrade", title: "升级装备部位或抽取天赋 1 次", targetCount: 1, currentCount: 0, rewardGold: 3500, rewardGems: 80, claimed: false),
            DailyTaskItem(id: "dt_chest", title: "开启任意宝箱或挖掘符文 1 次", targetCount: 1, currentCount: 0, rewardGold: 5000, rewardGems: 120, claimed: false),
            DailyTaskItem(id: "dt_mode", title: "挑战通天塔/竞技场/封印之战 1 次", targetCount: 1, currentCount: 0, rewardGold: 6000, rewardGems: 150, claimed: false)
        ]
    }
}
