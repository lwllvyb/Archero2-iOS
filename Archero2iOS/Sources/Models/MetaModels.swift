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
    static let currentSaveVersion: Int = 2

    var saveVersion: Int = PlayerSaveData.currentSaveVersion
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
    var sfxVolume: Double = 0.85
    var hapticsEnabled: Bool = true
    var damageNumbersEnabled: Bool = true
    var shakeStrength: Double = 0.75
    var reduceFlashing: Bool = false
    var reduceCameraMotion: Bool = false
    var dailyGiftClaimedDay: String = ""

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = PlayerSaveData()
        saveVersion = try c.decodeIfPresent(Int.self, forKey: .saveVersion) ?? 1
        playerLevel = try c.decodeIfPresent(Int.self, forKey: .playerLevel) ?? d.playerLevel
        playerExp = try c.decodeIfPresent(Int.self, forKey: .playerExp) ?? d.playerExp
        gold = try c.decodeIfPresent(Int.self, forKey: .gold) ?? d.gold
        gems = try c.decodeIfPresent(Int.self, forKey: .gems) ?? d.gems
        energy = try c.decodeIfPresent(Int.self, forKey: .energy) ?? d.energy
        maxEnergy = try c.decodeIfPresent(Int.self, forKey: .maxEnergy) ?? d.maxEnergy
        lastEnergyUpdate = try c.decodeIfPresent(Date.self, forKey: .lastEnergyUpdate) ?? d.lastEnergyUpdate
        silverKeys = try c.decodeIfPresent(Int.self, forKey: .silverKeys) ?? d.silverKeys
        obsidianKeys = try c.decodeIfPresent(Int.self, forKey: .obsidianKeys) ?? d.obsidianKeys
        chromaticKeys = try c.decodeIfPresent(Int.self, forKey: .chromaticKeys) ?? d.chromaticKeys
        wishCoins = try c.decodeIfPresent(Int.self, forKey: .wishCoins) ?? d.wishCoins
        runeShovels = try c.decodeIfPresent(Int.self, forKey: .runeShovels) ?? d.runeShovels
        enchantStones = try c.decodeIfPresent(Int.self, forKey: .enchantStones) ?? d.enchantStones
        arenaTickets = try c.decodeIfPresent(Int.self, forKey: .arenaTickets) ?? d.arenaTickets
        towerTickets = try c.decodeIfPresent(Int.self, forKey: .towerTickets) ?? d.towerTickets
        sealAttemptsLeft = try c.decodeIfPresent(Int.self, forKey: .sealAttemptsLeft) ?? d.sealAttemptsLeft
        goldCaveAttemptsLeft = try c.decodeIfPresent(Int.self, forKey: .goldCaveAttemptsLeft) ?? d.goldCaveAttemptsLeft
        slotLevels = try c.decodeIfPresent([String: Int].self, forKey: .slotLevels) ?? d.slotLevels
        slotScrolls = try c.decodeIfPresent([String: Int].self, forKey: .slotScrolls) ?? d.slotScrolls
        equipmentInventory = try c.decodeIfPresent([EquipmentItem].self, forKey: .equipmentInventory) ?? d.equipmentInventory
        equippedGearIds = try c.decodeIfPresent([String: UUID].self, forKey: .equippedGearIds) ?? d.equippedGearIds
        runeInventory = try c.decodeIfPresent([RuneItem].self, forKey: .runeInventory) ?? d.runeInventory
        equippedEnhancementRuneIds = try c.decodeIfPresent([UUID].self, forKey: .equippedEnhancementRuneIds) ?? d.equippedEnhancementRuneIds
        equippedAbilityRuneIds = try c.decodeIfPresent([UUID].self, forKey: .equippedAbilityRuneIds) ?? d.equippedAbilityRuneIds
        equippedBlessingRuneIds = try c.decodeIfPresent([UUID].self, forKey: .equippedBlessingRuneIds) ?? d.equippedBlessingRuneIds
        equippedEtchedRuneIds = try c.decodeIfPresent([UUID].self, forKey: .equippedEtchedRuneIds) ?? d.equippedEtchedRuneIds
        heroProgress = try c.decodeIfPresent([String: HeroProgress].self, forKey: .heroProgress) ?? d.heroProgress
        activeHeroId = try c.decodeIfPresent(String.self, forKey: .activeHeroId) ?? d.activeHeroId
        resonanceHeroIds = try c.decodeIfPresent([String].self, forKey: .resonanceHeroIds) ?? d.resonanceHeroIds
        talentCardStars = try c.decodeIfPresent([String: Int].self, forKey: .talentCardStars) ?? d.talentCardStars
        talentCardCopies = try c.decodeIfPresent([String: Int].self, forKey: .talentCardCopies) ?? d.talentCardCopies
        artifactProgress = try c.decodeIfPresent([String: ArtifactProgress].self, forKey: .artifactProgress) ?? d.artifactProgress
        unlockedChapter = try c.decodeIfPresent(Int.self, forKey: .unlockedChapter) ?? d.unlockedChapter
        highestClearedChapter = try c.decodeIfPresent(Int.self, forKey: .highestClearedChapter) ?? d.highestClearedChapter
        selectedChapter = try c.decodeIfPresent(Int.self, forKey: .selectedChapter) ?? d.selectedChapter
        skyTowerFloor = try c.decodeIfPresent(Int.self, forKey: .skyTowerFloor) ?? d.skyTowerFloor
        arenaRating = try c.decodeIfPresent(Int.self, forKey: .arenaRating) ?? d.arenaRating
        arenaWins = try c.decodeIfPresent(Int.self, forKey: .arenaWins) ?? d.arenaWins
        sealBestDamage = try c.decodeIfPresent(Int.self, forKey: .sealBestDamage) ?? d.sealBestDamage
        goldCaveBestWave = try c.decodeIfPresent(Int.self, forKey: .goldCaveBestWave) ?? d.goldCaveBestWave
        totalKills = try c.decodeIfPresent(Int.self, forKey: .totalKills) ?? d.totalKills
        totalBattles = try c.decodeIfPresent(Int.self, forKey: .totalBattles) ?? d.totalBattles
        gachaPity = try c.decodeIfPresent(GachaPityState.self, forKey: .gachaPity) ?? d.gachaPity
        dailyTasks = try c.decodeIfPresent([DailyTaskItem].self, forKey: .dailyTasks) ?? d.dailyTasks
        soundEnabled = try c.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? d.soundEnabled
        sfxVolume = try c.decodeIfPresent(Double.self, forKey: .sfxVolume) ?? d.sfxVolume
        hapticsEnabled = try c.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? d.hapticsEnabled
        damageNumbersEnabled = try c.decodeIfPresent(Bool.self, forKey: .damageNumbersEnabled) ?? d.damageNumbersEnabled
        shakeStrength = try c.decodeIfPresent(Double.self, forKey: .shakeStrength) ?? d.shakeStrength
        reduceFlashing = try c.decodeIfPresent(Bool.self, forKey: .reduceFlashing) ?? d.reduceFlashing
        reduceCameraMotion = try c.decodeIfPresent(Bool.self, forKey: .reduceCameraMotion) ?? d.reduceCameraMotion
        dailyGiftClaimedDay = try c.decodeIfPresent(String.self, forKey: .dailyGiftClaimedDay) ?? d.dailyGiftClaimedDay
    }
}
