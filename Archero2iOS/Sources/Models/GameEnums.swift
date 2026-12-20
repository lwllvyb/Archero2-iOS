import SwiftUI

// MARK: - Rarity System (Normal -> Chaotic)

enum ItemRarity: Int, Codable, CaseIterable, Comparable, Hashable {
    case normal = 0        // 普通 (白/灰)
    case fine = 1          // 精良 (绿)
    case rare = 2          // 稀有 (蓝)
    case epic = 3          // 史诗 (紫)
    case epicPlus1 = 4     // 史诗+1
    case epicPlus2 = 5     // 史诗+2
    case legendary = 6     // 传说 (金/橙)
    case legendaryPlus1 = 7
    case legendaryPlus2 = 8
    case legendaryPlus3 = 9
    case mythic = 10       // 神话 (红 - S装专属)
    case chaotic = 11      // 混沌 (炫彩红金 - S装专属)

    static func < (lhs: ItemRarity, rhs: ItemRarity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .normal: return "普通"
        case .fine: return "精良"
        case .rare: return "稀有"
        case .epic: return "史诗"
        case .epicPlus1: return "史诗+1"
        case .epicPlus2: return "史诗+2"
        case .legendary: return "传说"
        case .legendaryPlus1: return "传说+1"
        case .legendaryPlus2: return "传说+2"
        case .legendaryPlus3: return "传说+3"
        case .mythic: return "神话"
        case .chaotic: return "混沌"
        }
    }

    var color: Color {
        switch self {
        case .normal: return Color(red: 0.72, green: 0.75, blue: 0.80)
        case .fine: return Color(red: 0.28, green: 0.84, blue: 0.45)
        case .rare: return Color(red: 0.24, green: 0.62, blue: 0.98)
        case .epic, .epicPlus1, .epicPlus2: return Color(red: 0.72, green: 0.34, blue: 0.98)
        case .legendary, .legendaryPlus1, .legendaryPlus2, .legendaryPlus3: return Color(red: 0.98, green: 0.68, blue: 0.16)
        case .mythic: return Color(red: 0.95, green: 0.24, blue: 0.28)
        case .chaotic: return Color(red: 1.0, green: 0.36, blue: 0.62)
        }
    }

    var statMultiplier: Double {
        switch self {
        case .normal: return 1.0
        case .fine: return 1.25
        case .rare: return 1.6
        case .epic: return 2.1
        case .epicPlus1: return 2.45
        case .epicPlus2: return 2.85
        case .legendary: return 3.5
        case .legendaryPlus1: return 4.1
        case .legendaryPlus2: return 4.8
        case .legendaryPlus3: return 5.6
        case .mythic: return 7.2
        case .chaotic: return 9.5
        }
    }

    var plusBadge: String? {
        switch self {
        case .epicPlus1, .legendaryPlus1: return "+1"
        case .epicPlus2, .legendaryPlus2: return "+2"
        case .legendaryPlus3: return "+3"
        case .chaotic: return "MAX"
        default: return nil
        }
    }

    var nextRarity: ItemRarity? {
        ItemRarity(rawValue: rawValue + 1)
    }

    func maxAllowedRarity(isSTier: Bool) -> ItemRarity {
        isSTier ? .chaotic : .legendaryPlus3
    }
}

// MARK: - Equipment & Build Archetypes

enum GearSlot: String, Codable, CaseIterable, Identifiable {
    case weapon = "weapon"
    case amulet = "amulet"
    case ring = "ring"
    case armor = "armor"
    case helmet = "helmet"
    case boots = "boots"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .weapon: return "武器"
        case .amulet: return "护符"
        case .ring: return "戒指"
        case .armor: return "护甲"
        case .helmet: return "头盔"
        case .boots: return "战靴"
        }
    }

    var iconName: String {
        switch self {
        case .weapon: return "bolt.horizontal.fill"
        case .amulet: return "sparkles"
        case .ring: return "circle.hexagongrid.fill"
        case .armor: return "shield.fill"
        case .helmet: return "crown.fill"
        case .boots: return "figure.run"
        }
    }

    var isAttackSlot: Bool {
        switch self {
        case .weapon, .amulet, .ring: return true
        case .armor, .helmet, .boots: return false
        }
    }
}

enum WeaponArchetype: String, Codable, CaseIterable {
    case beamStaff = "beam_staff"   // 光束法杖 / 神谕长枪 (连击穿透激光)
    case crossbow = "crossbow"      // 英雄长弓 / 龙骑弩 (高速爆破箭矢)
    case claws = "claws"            // 灵巧拳套 / 狮鹫利爪 (近战高暴击月牙波)

    var displayName: String {
        switch self {
        case .beamStaff: return "连击光束"
        case .crossbow: return "爆破弓弩"
        case .claws: return "近战利爪"
        }
    }

    var baseAttackInterval: Double {
        switch self {
        case .beamStaff: return 0.72
        case .crossbow: return 0.56
        case .claws: return 0.38
        }
    }

    var baseRange: Double {
        switch self {
        case .beamStaff: return 420
        case .crossbow: return 460
        case .claws: return 235
        }
    }
}

enum GearSetType: String, Codable, CaseIterable, Identifiable {
    case echo = "echo"                 // 回响套 (普通连击)
    case oracle = "oracle"             // 神谕套 (S连击)
    case destruction = "destruction"   // 毁灭套 (普通爆破)
    case dragoon = "dragoon"           // 龙骑套 (S爆破)
    case decisiveness = "decisiveness" // 决断套 (普通近战暴击)
    case griffin = "griffin"           // 狮鹫套 (S近战暴击)

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .echo: return "回响"
        case .oracle: return "神谕"
        case .destruction: return "毁灭"
        case .dragoon: return "龙骑"
        case .decisiveness: return "决断"
        case .griffin: return "狮鹫"
        }
    }

    var isSTier: Bool {
        switch self {
        case .oracle, .dragoon, .griffin: return true
        case .echo, .destruction, .decisiveness: return false
        }
    }

    var weaponArchetype: WeaponArchetype {
        switch self {
        case .echo, .oracle: return .beamStaff
        case .destruction, .dragoon: return .crossbow
        case .decisiveness, .griffin: return .claws
        }
    }

    var buildSummary: String {
        switch self {
        case .echo, .oracle: return "连击增伤 · 追踪穿透"
        case .destruction, .dragoon: return "爆破陨石 · 范围轰炸"
        case .decisiveness, .griffin: return "近战暴击 · 旋转护盾"
        }
    }

    var accentColor: Color {
        switch self {
        case .echo, .oracle: return Color(red: 0.28, green: 0.80, blue: 1.0)
        case .destruction, .dragoon: return Color(red: 1.0, green: 0.45, blue: 0.22)
        case .decisiveness, .griffin: return Color(red: 0.96, green: 0.78, blue: 0.24)
        }
    }
}

// MARK: - Skills & Elements

enum SkillRarity: Int, Codable, CaseIterable, Comparable {
    case fine = 0
    case rare = 1
    case epic = 2
    case legendary = 3

    static func < (lhs: SkillRarity, rhs: SkillRarity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .fine: return "精良"
        case .rare: return "稀有"
        case .epic: return "史诗"
        case .legendary: return "传说"
        }
    }

    var color: Color {
        switch self {
        case .fine: return Color(red: 0.28, green: 0.84, blue: 0.45)
        case .rare: return Color(red: 0.24, green: 0.62, blue: 0.98)
        case .epic: return Color(red: 0.74, green: 0.36, blue: 0.98)
        case .legendary: return Color(red: 1.0, green: 0.72, blue: 0.16)
        }
    }

    var devilHPCostRatio: Double {
        switch self {
        case .fine: return 0.12
        case .rare: return 0.15
        case .epic: return 0.23
        case .legendary: return 0.30
        }
    }
}

enum SkillCategory: String, Codable, CaseIterable {
    case mainWeapon = "main_weapon"
    case circle = "circle"
    case strike = "strike"
    case sprite = "sprite"
    case meteor = "meteor"
    case element = "element"
    case survival = "survival"

    var displayName: String {
        switch self {
        case .mainWeapon: return "主武器"
        case .circle: return "旋转球"
        case .strike: return "飞剑"
        case .sprite: return "精灵"
        case .meteor: return "流星魔药"
        case .element: return "元素"
        case .survival: return "生存光环"
        }
    }
}

enum SkillProviderType: String, Codable {
    case levelUp = "level_up"
    case valkyrie = "valkyrie"
    case angel = "angel"
    case devil = "devil"
    case luckyWheel = "lucky_wheel"

    var title: String {
        switch self {
        case .levelUp: return "等级提升 · 选择技能"
        case .valkyrie: return "女武神赐福"
        case .angel: return "天使的庇佑"
        case .devil: return "小恶魔交易"
        case .luckyWheel: return "幸运转盘"
        }
    }

    var subtitle: String {
        switch self {
        case .levelUp: return "从以下 3 个随机技能中选择 1 个"
        case .valkyrie: return "高阶稀有与传说技能补给"
        case .angel: return "恢复生命或强化续航能力"
        case .devil: return "献祭部分基础最大生命值，换取强力秘技"
        case .luckyWheel: return "转动命运之轮获得额外强化"
        }
    }
}

enum ElementType: String, Codable, CaseIterable {
    case none
    case fire
    case ice
    case lightning
    case poison

    var color: Color {
        switch self {
        case .none: return .white
        case .fire: return Color(red: 1.0, green: 0.42, blue: 0.16)
        case .ice: return Color(red: 0.32, green: 0.85, blue: 1.0)
        case .lightning: return Color(red: 0.56, green: 0.68, blue: 1.0)
        case .poison: return Color(red: 0.44, green: 0.92, blue: 0.36)
        }
    }
}

// MARK: - Runes

enum RuneCategory: String, Codable, CaseIterable {
    case enhancement = "enhancement" // 增强符文 (左4孔)
    case ability = "ability"         // 能力符文 (右4孔)
    case blessing = "blessing"       // 祝福符文 (中2孔)
    case etched = "etched"           // 铭刻符文 (中3孔)

    var displayName: String {
        switch self {
        case .enhancement: return "增强符文"
        case .ability: return "能力符文"
        case .blessing: return "祝福符文"
        case .etched: return "铭刻符文"
        }
    }

    var maxSlots: Int {
        switch self {
        case .enhancement: return 4
        case .ability: return 4
        case .blessing: return 2
        case .etched: return 3
        }
    }
}

// MARK: - Game Modes & Chapters

enum GameMode: String, Codable, CaseIterable, Identifiable {
    case campaign = "campaign"
    case skyTower = "sky_tower"
    case pvpArena = "pvp_arena"
    case sealBattle = "seal_battle"
    case goldCave = "gold_cave"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .campaign: return "主线章节"
        case .skyTower: return "通天塔"
        case .pvpArena: return "竞技场"
        case .sealBattle: return "封印之战"
        case .goldCave: return "金币洞窟"
        }
    }
}

enum ChapterFormat: String, Codable {
    case classic50      // 50波房间闯关 (每10波Boss, x5女武神, x9天使)
    case defense50      // 50波单图防守 (红心/魔药保留在地面)
    case timedSurvival  // 限时生存 (3分钟/6分钟, 定时Boss与补给)

    var badgeText: String {
        switch self {
        case .classic50: return "50波闯关"
        case .defense50: return "单图防守"
        case .timedSurvival: return "限时生存"
        }
    }
}

enum EnemyArchetype: String, Codable, CaseIterable {
    case slimeRusher     // 近战史莱姆冲锋
    case skeletonArcher  // 骷髅射手直线箭
    case batSwarm        // 高速蝙蝠
    case fireMage        // 火焰法师三连发
    case stoneGolem      // 重甲石头人震荡波
    case turretPlant     // 固定炮台花四向连射
    case bomberImp       // 自爆小鬼
    case bossTroll       // Boss 1: 荒原巨魔领主
    case bossNecromancer // Boss 2: 暗影死灵法师
    case bossInferno     // Boss 3: 熔岩炎魔君主
    case bossFrostWyrm   // Boss 4: 寒冰巨龙
    case bossVoidAngel   // Boss 5: 虚空堕落天使
    case bossHydra       // Boss 6: 深海九头蛇
    case bossStormTitan  // Boss 7: 雷霆泰坦
    case bossCrimsonLord // Boss 8: 猩红魔尊

    var isBoss: Bool {
        switch self {
        case .bossTroll, .bossNecromancer, .bossInferno, .bossFrostWyrm,
             .bossVoidAngel, .bossHydra, .bossStormTitan, .bossCrimsonLord:
            return true
        default:
            return false
        }
    }
}

enum ObstacleKind: String, Codable, CaseIterable {
    case stone   // 不可穿透巨石：阻挡移动与子弹（穿墙可过，反弹可弹）
    case wall    // 砖石围墙：连片掩体，阻挡移动与子弹
    case water   // 水域/护城河：阻挡地面移动，但子弹与瞄准视线可飞越！
    case spikes  // 地刺陷阱：可通行，周期升起造成穿刺伤害
    case barrel  // 爆裂炸药桶：阻挡移动与子弹，击碎触发范围大爆炸！

    var blocksGroundMovement: Bool {
        switch self {
        case .stone, .wall, .water, .barrel: return true
        case .spikes: return false
        }
    }

    var blocksProjectiles: Bool {
        switch self {
        case .stone, .wall, .barrel: return true
        case .water, .spikes: return false
        }
    }

    var isDestructible: Bool {
        self == .barrel
    }

    var displayName: String {
        switch self {
        case .stone: return "巨石"
        case .wall: return "围墙"
        case .water: return "水域"
        case .spikes: return "地刺"
        case .barrel: return "爆裂桶"
        }
    }
}
