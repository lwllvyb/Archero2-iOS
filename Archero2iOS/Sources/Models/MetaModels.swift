import Foundation

// MARK: - Equipment Item

struct EquipmentTemplate: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let slot: GearSlot
    let setType: GearSetType
    let baseStat: Double // ATK for attack slots, HP for defense slots
    let epicPassive: String
    let legendaryPassive: String
    let mythicPassive: String?
}

struct EquipmentItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    let templateId: String
    var rarity: ItemRarity

    var template: EquipmentTemplate {
        GameCatalog.equipmentTemplate(for: templateId)
    }

    var isSTier: Bool {
        template.setType.isSTier
    }

    func statValue(slotLevel: Int) -> Double {
        let levelBonus = 1.0 + Double(max(0, slotLevel - 1)) * 0.14
        let sBonus = isSTier ? 1.38 : 1.0
        return (template.baseStat * rarity.statMultiplier * levelBonus * sBonus).rounded()
    }
}

// MARK: - Rune Item

struct RuneTemplate: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let category: RuneCategory
    let affinity: SkillCategory?
    let baseATK: Double
    let baseHP: Double
    let effectSummary: String
    let epicBonusDescription: String
    let iconName: String
}

struct RuneItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    let templateId: String
    var rarity: ItemRarity
    var enchantLevel: Int = 0

    var template: RuneTemplate {
        GameCatalog.runeTemplate(for: templateId)
    }

    var atkBonus: Double {
        let enchantMult = 1.0 + Double(enchantLevel) * 0.08
        return (template.baseATK * rarity.statMultiplier * enchantMult).rounded()
    }

    var hpBonus: Double {
        let enchantMult = 1.0 + Double(enchantLevel) * 0.08
        return (template.baseHP * rarity.statMultiplier * enchantMult).rounded()
    }
}

// MARK: - Hero System

struct HeroTemplate: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let title: String
    let rarity: ItemRarity
    let baseATK: Double
    let baseHP: Double
    let unlockCostGems: Int
    let shardsToUnlock: Int
    let passiveName: String
    let passiveDescription: String
    let primaryColorHex: String
    let secondaryColorHex: String
    let iconName: String
}

struct HeroProgress: Codable, Hashable {
    var unlocked: Bool
    var level: Int
    var stars: Int
    var shards: Int
}

// MARK: - Talent Cards

struct TalentCardTemplate: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let description: String
    let iconName: String
    let isGlory: Bool
    let maxStars: Int
    let statPerStar: Double
}

// MARK: - Artifacts

struct ArtifactTemplate: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let rarity: ItemRarity
    let atkBonusBase: Double
    let hpBonusBase: Double
    let critBonusPercent: Double
    let effectDescription: String
    let iconName: String
}

struct ArtifactProgress: Codable, Hashable {
    var unlocked: Bool
    var stars: Int
    var shards: Int
}

// MARK: - Chapter & Tasks

struct ChapterDefinition: Identifiable, Codable, Hashable {
    let id: Int
    let name: String
    let subtitle: String
    let format: ChapterFormat
    let totalWaves: Int
    let durationSeconds: Int // used for timedSurvival
    let recommendedPower: Int
    let themeColorHex: String
    let floorColorHex: String
    let bossArchetype: EnemyArchetype
    let requiredTowerFloor: Int
    let goldReward: Int
    let gemReward: Int
}

struct DailyTaskItem: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let targetCount: Int
    var currentCount: Int
    let rewardGold: Int
    let rewardGems: Int
    var claimed: Bool
}

struct GachaPityState: Codable {
    var obsidianEpicPity: Int = 0
    var chromaticEpicPity: Int = 0
    var chromaticSPity: Int = 0
    var mythstoneEpicPity: Int = 0
    var mythstoneSPity: Int = 0
    var mythstoneFeaturedSet: GearSetType = .oracle
    var wishArtifactPity: Int = 0
}

// MARK: - Persistent Player Save Data

struct PlayerSaveData: Codable {
    var playerLevel: Int = 1
    var playerExp: Int = 0
    var gold: Int = 15000
    var gems: Int = 2400
    var energy: Int = 40
    var maxEnergy: Int = 50
    var lastEnergyUpdate: Date = Date()

    var silverKeys: Int = 5
    var obsidianKeys: Int = 3
    var chromaticKeys: Int = 4
    var wishCoins: Int = 5
    var runeShovels: Int = 9
    var enchantStones: Int = 12
    var arenaTickets: Int = 5
    var towerTickets: Int = 6
    var sealAttemptsLeft: Int = 2
    var goldCaveAttemptsLeft: Int = 2

    // Shared Slot Levels & Scrolls (Archero 2 signature mechanic)
    var slotLevels: [String: Int] = [
        GearSlot.weapon.rawValue: 1,
        GearSlot.amulet.rawValue: 1,
        GearSlot.ring.rawValue: 1,
        GearSlot.armor.rawValue: 1,
        GearSlot.helmet.rawValue: 1,
        GearSlot.boots.rawValue: 1
    ]
    var slotScrolls: [String: Int] = [
        GearSlot.weapon.rawValue: 30,
        GearSlot.amulet.rawValue: 25,
        GearSlot.ring.rawValue: 25,
        GearSlot.armor.rawValue: 30,
        GearSlot.helmet.rawValue: 25,
        GearSlot.boots.rawValue: 25
    ]

    var equipmentInventory: [EquipmentItem] = []
    var equippedGearIds: [String: UUID] = [:]

    var runeInventory: [RuneItem] = []
    var equippedEnhancementRuneIds: [UUID] = []
    var equippedAbilityRuneIds: [UUID] = []
    var equippedBlessingRuneIds: [UUID] = []
    var equippedEtchedRuneIds: [UUID] = []

    var heroProgress: [String: HeroProgress] = [:]
    var activeHeroId: String = "hero_alex"
    var resonanceHeroIds: [String] = []

    var talentCardStars: [String: Int] = [:]
    var talentCardCopies: [String: Int] = [:]

    var artifactProgress: [String: ArtifactProgress] = [:]

    var unlockedChapter: Int = 1
    var highestClearedChapter: Int = 0
    var selectedChapter: Int = 1
    var skyTowerFloor: Int = 1
    var arenaRating: Int = 1000
    var arenaWins: Int = 0
    var sealBestDamage: Int = 0
    var goldCaveBestWave: Int = 0
    var totalKills: Int = 0
    var totalBattles: Int = 0

    var gachaPity: GachaPityState = GachaPityState()
    var dailyTasks: [DailyTaskItem] = []
    var soundEnabled: Bool = true
    var hapticsEnabled: Bool = true
    var damageNumbersEnabled: Bool = true
    var dailyGiftClaimedDay: String = ""
}
