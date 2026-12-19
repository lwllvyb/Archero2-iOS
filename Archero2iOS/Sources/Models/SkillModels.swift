import Foundation

// MARK: - Skill Definition

struct SkillDefinition: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let description: String
    let rarity: SkillRarity
    let category: SkillCategory
    let iconName: String
    let maxStacks: Int
    let providers: Set<SkillProviderType>
}

// MARK: - Computed Player Meta Stats (Pre-Combat)

struct ComputedPlayerStats {
    var baseATK: Double
    var baseMaxHP: Double
    var baseCritRate: Double
    var baseCritMultiplier: Double
    var baseMoveSpeed: Double
    var baseAttackSpeedBonus: Double
    var baseDodgeRate: Double
    var baseDamageReduction: Double
    var weaponArchetype: WeaponArchetype
    var weaponSet: GearSetType
    var weaponRarity: ItemRarity
    var armorRarity: ItemRarity
    var armorSet: GearSetType?
    var activeHeroId: String
    var resonanceHeroIds: [String]
    var activeRuneIds: [String]
    var etchedRuneIds: [String]
    var startingSkillBonus: Bool
    var combatPower: Int
}

// MARK: - Archero 2 Hybrid Damage & Attack Speed Calculator

struct InRunCombatModifiers {
    // 3 Multiplicative Damage Categories from Archero 2
    var attackPowerBonus: Double = 0.0     // Category 1: ATK PWR %
    var mainWeaponDMGBonus: Double = 0.0   // Category 2: Main Weapon DMG %
    var globalDMGBonus: Double = 0.0       // Category 3: General DMG %

    var maxHPBonus: Double = 0.0
    var attackSpeedBonus: Double = 0.0
    var moveSpeedBonus: Double = 0.0
    var critRateBonus: Double = 0.0
    var critDamageBonus: Double = 0.0
    var dodgeRateBonus: Double = 0.0
    var luckBonus: Double = 0.0
    var sizeScale: Double = 1.0
    var rangeLimit: Double? = nil

    // Main Weapon Projectile Modifiers
    var frontArrows: Int = 1
    var diagonalPairs: Int = 0
    var rearArrows: Int = 0
    var multishotVolleys: Int = 1
    var trackingEye: Bool = false
    var piercing: Bool = false
    var wallPiercing: Bool = false
    var wallBounces: Int = 0
    var ricochetCount: Int = 0
    var splitShot: Bool = false
    var chargedArrow: Bool = false
    var energyBeam: Bool = false
    var energyRing: Bool = false
    var weaponEnchantment: Bool = false
    var lightwingChance: Double = 0.0
    var longRangePower: Bool = false
    var bossSlayer: Bool = false
    var swiftArrowDispersion: Bool = false

    // Dynamic Stacking Buffs
    var standStrongEnabled: Bool = false
    var demonSlayerEnabled: Bool = false
    var perilousFervorEnabled: Bool = false
    var woundedWarriorEnabled: Bool = false

    // Elemental Modifiers
    var hasBlaze: Bool = false
    var superBlaze: Bool = false
    var hasBolt: Bool = false
    var superBolt: Bool = false
    var hasVenom: Bool = false
    var superVenom: Bool = false
    var hasFreeze: Bool = false
    var superFreeze: Bool = false

    // Sub-Weapons: Circles, Strikes, Sprites, Meteors, Auras
    var circleElements: [ElementType] = []
    var neutralCircles: Int = 0
    var vampiricCircles: Int = 0
    var beamCircles: Int = 0
    var circleWeb: Bool = false
    var circleDamageBonus: Double = 0.0

    var assaultStrike: Bool = false
    var instantStrike: Bool = false
    var blitzStrike: Bool = false
    var pursuitStrike: Bool = false
    var riposteStrike: Bool = false
    var twinStrike: Bool = false
    var magicStrike: Bool = false
    var beamStrike: Bool = false
    var strikeDamageBonus: Double = 0.0

    var sprites: [String] = [] // flame, ice, lightning, venom, bomb, laser, king
    var spriteDamageBonus: Double = 0.0
    var spriteSpeedBonus: Double = 0.0

    var meteorPursuit: Bool = false
    var chainMeteors: Bool = false
    var demonslayerMeteor: Bool = false
    var superMeteor: Bool = false
    var potionTypes: Set<String> = []
    var abundantPotions: Bool = false

    // Defense & Utility
    var corrosiveField: Bool = false
    var slowField: Bool = false
    var fieryPath: Bool = false
    var cloudfooted: Bool = false
    var sacredProtection: Bool = false
    var angelicShelter: Bool = false
    var reviveCharges: Int = 0
    var demonRecovery: Bool = false
    var perilousRecovery: Bool = false
    var heartRecoveryMultiplier: Double = 1.0
    var underworldWarrior: Bool = false

    // MARK: - Attack Speed Breakpoint System (Archero 2 Authentic)

    func effectiveAttackInterval(baseInterval: Double, dynamicASBonus: Double) -> Double {
        var totalAS = attackSpeedBonus + dynamicASBonus
        if weaponEnchantment {
            // Archero 2: -28% penalty offset by +12% amplification on other AS skills
            let amplified = max(0, totalAS) * 1.12
            totalAS = amplified - 0.28
        }

        // Quantized breakpoint steps (mirrors Archero 2 frame breakpoints)
        let breakpoints: [(threshold: Double, multiplier: Double)] = [
            (-0.50, 0.72), (-0.25, 0.82), (0.0, 1.0),
            (0.15, 1.12), (0.30, 1.25), (0.50, 1.40),
            (0.75, 1.58), (1.05, 1.78), (1.40, 2.02),
            (1.80, 2.30), (2.25, 2.65), (2.80, 3.05),
            (3.50, 3.55)
        ]

        var asMult = 1.0
        for bp in breakpoints where totalAS >= bp.threshold {
            asMult = bp.multiplier
        }

        // Charged skills apply lowest multiplier (0.6x for Beam/Ring, 0.7x for Charged Arrow)
        var chargeMult = 1.0
        if energyBeam || energyRing {
            chargeMult = 0.60
        } else if chargedArrow {
            chargeMult = 0.70
        }

        let multishotExtraSeconds = Double(max(0, multishotVolleys - 1)) * (8.0 / 60.0)
        let rawInterval = (baseInterval / (asMult * chargeMult)) + multishotExtraSeconds
        return max(0.11, rawInterval)
    }

    // MARK: - Hybrid 3-Category Damage Calculation

    func calculateMainWeaponDamage(
        baseATK: Double,
        dynamicATKBonus: Double,
        distanceRatio: Double,
        isBoss: Bool,
        isVulnerable: Bool,
        critRate: Double,
        critMultiplier: Double,
        comboBonus: Double
    ) -> (damage: Double, isCrit: Bool, isLightwing: Bool) {
        let cat1ATK = max(0.25, 1.0 + attackPowerBonus + dynamicATKBonus + comboBonus)
        let cat2Main = max(0.30, 1.0 + mainWeaponDMGBonus)

        var cat3DMG = 1.0 + globalDMGBonus
        if longRangePower {
            cat3DMG += min(0.40, max(0.01, distanceRatio * 0.40))
        }
        if bossSlayer && isBoss {
            cat3DMG += 0.25
        }
        var isLightwing = false
        if lightwingChance > 0 && Double.random(in: 0...1) < lightwingChance {
            cat3DMG += 1.0
            isLightwing = true
        }
        cat3DMG = max(0.25, cat3DMG)

        let totalCritRate = min(0.92, critRate + critRateBonus + (luckBonus * 0.15))
        let isCrit = Double.random(in: 0...1) < totalCritRate
        let critFactor = isCrit ? (critMultiplier + critDamageBonus) : 1.0
        let vulnFactor = isVulnerable ? 1.35 : 1.0

        let finalDMG = baseATK * cat1ATK * cat2Main * cat3DMG * critFactor * vulnFactor
        return (max(1.0, finalDMG), isCrit, isLightwing)
    }

    func calculateSubSourceDamage(
        baseATK: Double,
        sourceMultiplier: Double,
        sourceSpecificBonus: Double,
        dynamicATKBonus: Double,
        isVulnerable: Bool
    ) -> Double {
        let cat1ATK = max(0.25, 1.0 + attackPowerBonus + dynamicATKBonus)
        let vulnFactor = isVulnerable ? 1.35 : 1.0
        return max(1.0, baseATK * sourceMultiplier * cat1ATK * (1.0 + sourceSpecificBonus) * vulnFactor)
    }
}
