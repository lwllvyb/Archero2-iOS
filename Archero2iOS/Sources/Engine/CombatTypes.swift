import Foundation
import Combine

// MARK: - Battle Launch Configuration

struct BattleLaunchConfig: Identifiable {
    let id = UUID()
    let mode: GameMode
    let chapter: ChapterDefinition
    let towerFloor: Int
    let towerModifier: String?
    let playerStats: ComputedPlayerStats
    let damageNumbersEnabled: Bool
    let shakeStrength: Double
    let reduceFlashing: Bool
    let reduceCameraMotion: Bool
}

// MARK: - Skill Offer Modal Model

struct SkillOfferModal: Identifiable {
    let id = UUID()
    let provider: SkillProviderType
    let skills: [SkillDefinition]
    let devilHPCosts: [String: Int] // skillId -> HP cost
}

// MARK: - Battle Result Summary

struct BattleResultSummary: Identifiable {
    let id = UUID()
    let mode: GameMode
    let victory: Bool
    let wavesCleared: Int
    let totalWaves: Int
    let kills: Int
    let totalDamageDealt: Int
    let durationSeconds: Int
    let rewardGold: Int
    let rewardGems: Int
    let rewardScrolls: [GearSlot: Int]
    let droppedGear: [EquipmentItem]
    let droppedRunes: [RuneItem]
    let newTowerFloor: Int?
    let arenaRatingDelta: Int?
    let sealNewRecord: Bool
}

// MARK: - Live Combat HUD State

@MainActor
final class CombatHUDModel: ObservableObject {
    @Published var currentHP: Double = 1000
    @Published var maxHP: Double = 1000
    @Published var shieldStacks: Int = 0
    @Published var runLevel: Int = 1
    @Published var currentExp: Double = 0
    @Published var expToNextLevel: Double = 100
    @Published var currentWave: Int = 1
    @Published var totalWaves: Int = 20
    @Published var elapsedSeconds: Int = 0
    @Published var remainingSeconds: Int? = nil
    @Published var goldCollected: Int = 0
    @Published var killsCount: Int = 0
    @Published var comboCount: Int = 0
    @Published var totalDamageDealt: Int = 0
    @Published var liveDPS: Int = 0
    @Published var bossName: String? = nil
    @Published var bossHP: Double = 0
    @Published var bossMaxHP: Double = 1
    @Published var opponentHeroName: String? = nil
    @Published var opponentHP: Double = 0
    @Published var opponentMaxHP: Double = 1
    @Published var activeSkillIds: [String] = []
    @Published var activeSkillCounts: [String: Int] = [:]
    @Published var terrainLayoutName: String = ""
    @Published var bannerMessage: String? = nil
    @Published var pendingOffer: SkillOfferModal? = nil
    @Published var resultSummary: BattleResultSummary? = nil
    @Published var isPaused: Bool = false
    @Published var isAutoBattle: Bool = false
    @Published var speedMultiplier: Int = 1
    @Published var portalReady: Bool = false
    @Published var damageFlashToken: Int = 0
    @Published var lowHPWarning: Bool = false
}
