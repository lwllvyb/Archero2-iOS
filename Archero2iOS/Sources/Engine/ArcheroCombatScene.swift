import SpriteKit
import UIKit

final class ArcheroCombatScene: SKScene {
    // MARK: - External Bridge
    let config: BattleLaunchConfig
    let hud: CombatHUDModel
    var onBattleFinished: ((Bool, Int, Int, Int, Int, Int, Int) -> Void)?

    // MARK: - Arena Geometry & Camera Rig
    private var arenaRect: CGRect = .zero
    private var safeTopInset: CGFloat = 0
    private var safeBottomInset: CGFloat = 0
    private let cameraPivotNode = SKNode()
    private let worldNode = SKNode()
    private let floorLayer = SKNode()
    private let telegraphLayer = SKNode()
    private let entityLayer = SKNode()
    private let projectileLayer = SKNode()
    private let fxLayer = SKNode()
    private let uiLayer = SKNode()

    private final class ArenaObstacle {
        let id = UUID()
        let kind: ObstacleKind
        let rect: CGRect
        let node: SKSpriteNode
        var hp: Double
        let maxHP: Double
        var spikesActive: Bool = false
        var cycleTimer: Double = 0
        var damageTickCooldown: Double = 0

        init(kind: ObstacleKind, rect: CGRect, node: SKSpriteNode, maxHP: Double = 100) {
            self.kind = kind
            self.rect = rect
            self.node = node
            self.hp = maxHP
            self.maxHP = maxHP
        }
    }

    private var obstacles: [ArenaObstacle] = []
    private var reachableSpawnPoints: [CGPoint] = []
    private let runTerrainSeed: UInt64 = UInt64.random(in: 1...UInt64.max)
    private var portalNode: SKShapeNode?
    private var portalPulseRing: SKShapeNode?

    // MARK: - Game-Feel (Trauma Shake, Hit-Stop, Camera Look-Ahead & Accessibility)
    private enum FeedbackTier {
        case small
        case medium
        case large
    }

    private var runtimeShakeStrength: Double = 0.75
    private var runtimeReduceFlashing: Bool = false
    private var runtimeReduceCameraMotion: Bool = false

    private var cameraTrauma: Double = 0
    private var cameraShakeTime: Double = 0
    private var cameraPanOffset: CGPoint = .zero
    private var cameraZoomOffset: CGFloat = 0

    // Single-owner real-time hit-stop (survives overlapping impacts, never locks input)
    private var hitStopUntil: CFTimeInterval = 0
    private var hitStopSlowScale: Double = 1.0

    // WCAG 2.3.1 flash-rate limiter (<= 3 large screen flashes per 1s rolling window)
    private var recentFlashTimes: [CFTimeInterval] = []

    // MARK: - Object Pools (Particles & Damage Labels)
    private var particlePool: [SKSpriteNode] = []
    private var damageLabelPool: [SKLabelNode] = []
    private let maxParticlePoolSize = 72
    private let maxDamageLabelPoolSize = 28

    // MARK: - Player Entity & State
    private var playerNode: SKSpriteNode!
    private var targetLockRing: SKShapeNode!
    private var shieldRingNode: SKShapeNode!
    private var corrosiveAuraNode: SKShapeNode?
    private var slowAuraNode: SKShapeNode?

    private var playerHP: Double = 1000
    private var playerMaxHP: Double = 1000
    private var playerBaseMaxHP: Double = 1000
    private var shieldStacks: Int = 0
    private var invincibilityTimer: Double = 0
    private var frenzyTimer: Double = 0
    private var armorShieldCooldown: Double = 0

    // Movement & Joystick
    private var joystickTouch: UITouch?
    private var joystickOrigin: CGPoint = .zero
    private var joystickBaseNode: SKShapeNode!
    private var joystickKnobNode: SKShapeNode!
    private var moveVector: CGVector = .zero
    private var isMoving: Bool = false
    private var facingAngle: CGFloat = .pi / 2

    // Combat Cadence & Dynamic Stacks
    private var modifiers = InRunCombatModifiers()
    private var acquiredSkills: [String: Int] = [:]
    private var categoryAffinityCounts: [SkillCategory: Int] = [:]
    private var attackCooldown: Double = 0
    private var comboCount: Int = 0
    private var comboDecayTimer: Double = 0
    private var standStrongStacks: Int = 0
    private var demonSlayerStacks: Int = 0
    private var demonSlayerTimer: Double = 0
    private var woundedWarriorTimer: Double = 0
    private var tookDamageThisBoss: Bool = false
    private var shotCounter: Int = 0

    // Sub-Weapon Timers & Nodes
    private struct OrbitOrb {
        let node: SKSpriteNode
        let element: ElementType
        let isVampiric: Bool
        let isBeam: Bool
        var hitCooldowns: [ObjectIdentifier: Double]
        var beamTimer: Double
    }
    private var orbitOrbs: [OrbitOrb] = []
    private var orbitAngle: CGFloat = 0
    private var orbitPulsePhase: Double = 0
    private var circleWebNode: SKShapeNode?

    private struct SpriteAlly {
        let kind: String
        let node: SKSpriteNode
        var cooldown: Double
        var angleOffset: CGFloat
    }
    private var spriteAllies: [SpriteAlly] = []

    private var instantStrikeTimer: Double = 0
    private var beamStrikeTimer: Double = 0
    private var runeStrikeTimer: Double = 0
    private var superMeteorTimer: Double = 0
    private var elementDomainTimer: Double = 0
    private var cloudfootedTimer: Double = 0
    private var potionSpawnTimer: Double = 5.0
    private var fieryPathTimer: Double = 0
    private var perilousRecoveryTimer: Double = 0
    private var timedShieldTimer: Double = 0

    // MARK: - Enemies, Projectiles, Drops, Hazards
    private final class EnemyEntity {
        let id = UUID()
        let archetype: EnemyArchetype
        let isBoss: Bool
        let isPvPOpponent: Bool
        let node: SKSpriteNode
        let hpBarBg: SKShapeNode
        let hpBarFill: SKShapeNode
        var hp: Double
        var maxHP: Double
        let contactDamage: Double
        let moveSpeed: CGFloat
        let radius: CGFloat
        var aiTimer: Double
        var phaseCounter: Int = 0

        // Status Effects
        var burnTimer: Double = 0
        var burnTickTimer: Double = 0
        var burnDPS: Double = 0
        var poisonActive: Bool = false
        var poisonTickTimer: Double = 0
        var poisonDPS: Double = 0
        var poisonHitCooldown: Double = 0
        var freezeTimer: Double = 0
        var freezeImmunityTimer: Double = 0
        var superFreezePending: Bool = false
        var vulnerableTimer: Double = 0
        var spriteAweTimer: Double = 0
        var hitFlashTimer: Double = 0
        var knockbackVelocity: CGVector = .zero
        var windupTimer: Double = 0
        var isWindingUp: Bool = false
        var pendingAttackAngle: CGFloat = 0

        init(
            archetype: EnemyArchetype,
            isBoss: Bool,
            isPvPOpponent: Bool = false,
            node: SKSpriteNode,
            hpBarBg: SKShapeNode,
            hpBarFill: SKShapeNode,
            hp: Double,
            contactDamage: Double,
            moveSpeed: CGFloat,
            radius: CGFloat,
            aiTimer: Double
        ) {
            self.archetype = archetype
            self.isBoss = isBoss
            self.isPvPOpponent = isPvPOpponent
            self.node = node
            self.hpBarBg = hpBarBg
            self.hpBarFill = hpBarFill
            self.hp = hp
            self.maxHP = hp
            self.contactDamage = contactDamage
            self.moveSpeed = moveSpeed
            self.radius = radius
            self.aiTimer = aiTimer
        }
    }

    private final class ProjectileEntity {
        let node: SKSpriteNode
        let isPlayer: Bool
        let isSubWeapon: Bool // strike / sprite
        var velocity: CGVector
        let speed: CGFloat
        let damage: Double
        let isCrit: Bool
        let isLightwing: Bool
        let radius: CGFloat
        var lifetime: Double
        let originPoint: CGPoint
        var piercing: Bool
        var wallPiercing: Bool
        var wallBouncesLeft: Int
        var ricochetsLeft: Int
        var splitOnHit: Bool
        var homing: Bool
        var explosiveRadius: CGFloat
        var isMultiHitRing: Bool
        var multiHitRemaining: Int
        var hitEnemyIds: Set<UUID> = []
        var elements: Set<ElementType>
        var splitMiniStrike: Bool = false

        init(
            node: SKSpriteNode,
            isPlayer: Bool,
            isSubWeapon: Bool,
            velocity: CGVector,
            speed: CGFloat,
            damage: Double,
            isCrit: Bool,
            isLightwing: Bool,
            radius: CGFloat,
            lifetime: Double,
            originPoint: CGPoint,
            piercing: Bool,
            wallPiercing: Bool,
            wallBouncesLeft: Int,
            ricochetsLeft: Int,
            splitOnHit: Bool,
            homing: Bool,
            explosiveRadius: CGFloat,
            isMultiHitRing: Bool,
            multiHitRemaining: Int,
            elements: Set<ElementType>
        ) {
            self.node = node
            self.isPlayer = isPlayer
            self.isSubWeapon = isSubWeapon
            self.velocity = velocity
            self.speed = speed
            self.damage = damage
            self.isCrit = isCrit
            self.isLightwing = isLightwing
            self.radius = radius
            self.lifetime = lifetime
            self.originPoint = originPoint
            self.piercing = piercing
            self.wallPiercing = wallPiercing
            self.wallBouncesLeft = wallBouncesLeft
            self.ricochetsLeft = ricochetsLeft
            self.splitOnHit = splitOnHit
            self.homing = homing
            self.explosiveRadius = explosiveRadius
            self.isMultiHitRing = isMultiHitRing
            self.multiHitRemaining = multiHitRemaining
            self.elements = elements
        }
    }

    private struct DropEntity {
        let node: SKSpriteNode
        let kind: String // exp, gold, heart, potion_invincible, potion_frenzy
        let value: Double
        var magnetized: Bool
    }

    private struct FlamePatch {
        let node: SKShapeNode
        let position: CGPoint
        var lifetime: Double
        var tickTimer: Double
    }

    private var enemies: [EnemyEntity] = []
    private var projectiles: [ProjectileEntity] = []
    private var drops: [DropEntity] = []
    private var flamePatches: [FlamePatch] = []

    // MARK: - Wave & Progression State
    private var currentWave: Int = 1
    private var totalWaves: Int = 20
    private var waveClearedWaitingPortal: Bool = false
    private var waveTransitionTimer: Double = 0
    private var runLevel: Int = 1
    private var currentExp: Double = 0
    private var expToNext: Double = 90
    private var goldCollected: Int = 0
    private var killsCount: Int = 0
    private var totalDamageDealt: Double = 0
    private var elapsedTime: Double = 0
    private var timedSpawnTimer: Double = 0
    private var nextTimedSupplyMark: Double = 25
    private var midBossSpawned: Bool = false
    private var finalBossSpawned: Bool = false
    private var isSimulationPaused: Bool = false
    private var battleEnded: Bool = false
    private var lastUpdateTime: TimeInterval = 0
    private var hudSyncTimer: Double = 0
    private var pendingSkillQueue: [SkillProviderType] = []

    // Mode Flags
    private var isAutoBattle: Bool = false
    private var simulationSpeed: Double = 1.0
    private var noHeartsModifier: Bool = false
    private var fastEnemyModifier: Bool = false
    private var fastBulletModifier: Bool = false

    // MARK: - Init

    init(size: CGSize, config: BattleLaunchConfig, hud: CombatHUDModel, safeTopInset: CGFloat = 0, safeBottomInset: CGFloat = 0) {
        self.config = config
        self.hud = hud
        self.safeTopInset = safeTopInset
        self.safeBottomInset = safeBottomInset
        self.runtimeShakeStrength = config.shakeStrength
        self.runtimeReduceFlashing = config.reduceFlashing
        self.runtimeReduceCameraMotion = config.reduceCameraMotion
        super.init(size: size)
        self.scaleMode = .resizeFill
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Scene Setup

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(hexString: config.chapter.floorColorHex)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        cameraPivotNode.position = center
        worldNode.position = CGPoint(x: -center.x, y: -center.y)
        addChild(cameraPivotNode)
        cameraPivotNode.addChild(worldNode)
        worldNode.addChild(floorLayer)
        worldNode.addChild(telegraphLayer)
        worldNode.addChild(entityLayer)
        worldNode.addChild(projectileLayer)
        worldNode.addChild(fxLayer)
        addChild(uiLayer)

        prewarmObjectPools()
        setupArenaGeometry()
        setupModeRules()
        setupPlayer()
        setupJoystickNodes()
        applyMetaPassivesAndRunes()
        syncHUDImmediate()

        // Glory Talent or PvP auto-draft starts the run!
        if config.mode == .pvpArena {
            isAutoBattle = true
            DispatchQueue.main.async { self.hud.isAutoBattle = true }
            startPvPArenaDuel()
        } else {
            spawnWave(1)
            if config.playerStats.startingSkillBonus {
                queueSkillOffer(.levelUp)
            }
        }
    }

    override func willMove(from view: SKView) {
        resetCameraAndHitStop()
        super.willMove(from: view)
    }

    private func prewarmObjectPools() {
        let particleTex = SpriteTextureFactory.shared.particleTexture()
        for _ in 0..<24 {
            let p = SKSpriteNode(texture: particleTex, size: CGSize(width: 8, height: 8))
            p.zPosition = 32
            p.isHidden = true
            particlePool.append(p)
        }
        for _ in 0..<14 {
            let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            lbl.zPosition = 45
            lbl.isHidden = true
            damageLabelPool.append(lbl)
        }
    }

    private func setupArenaGeometry() {
        let padX: CGFloat = 20
        let topInset: CGFloat = max(148, safeTopInset + 112)
        let bottomInset: CGFloat = max(52, safeBottomInset + 36)
        arenaRect = CGRect(
            x: padX,
            y: bottomInset,
            width: max(280, size.width - padX * 2),
            height: max(380, size.height - topInset - bottomInset)
        )
        buildArenaFloor()
    }

    private func buildArenaFloor() {
        floorLayer.removeAllChildren()
        let themeColor = UIColor(hexString: config.chapter.themeColorHex)
        let floorColor = UIColor(hexString: config.chapter.floorColorHex)

        // Outer border frame with layered depth rim
        let outerGlow = SKShapeNode(rect: arenaRect.insetBy(dx: -3, dy: -3), cornerRadius: 20)
        outerGlow.fillColor = .clear
        outerGlow.strokeColor = themeColor.withAlphaComponent(0.22)
        outerGlow.lineWidth = 6
        floorLayer.addChild(outerGlow)

        let border = SKShapeNode(rect: arenaRect, cornerRadius: 18)
        border.fillColor = floorColor
        border.strokeColor = themeColor.withAlphaComponent(0.68)
        border.lineWidth = 3.5
        floorLayer.addChild(border)

        // Subtle tiled grid (kept quiet so foreground projectiles/silhouettes pop cleanly)
        let tileSize: CGFloat = 46
        let path = CGMutablePath()
        var x = arenaRect.minX + tileSize
        while x < arenaRect.maxX {
            path.move(to: CGPoint(x: x, y: arenaRect.minY + 4))
            path.addLine(to: CGPoint(x: x, y: arenaRect.maxY - 4))
            x += tileSize
        }
        var y = arenaRect.minY + tileSize
        while y < arenaRect.maxY {
            path.move(to: CGPoint(x: arenaRect.minX + 4, y: y))
            path.addLine(to: CGPoint(x: arenaRect.maxX - 4, y: y))
            y += tileSize
        }
        let grid = SKShapeNode(path: path)
        grid.strokeColor = themeColor.withAlphaComponent(0.10)
        grid.lineWidth = 1
        floorLayer.addChild(grid)

        // Center arena emblem (double concentric rune circle)
        let emblem = SKShapeNode(circleOfRadius: 56)
        emblem.position = CGPoint(x: arenaRect.midX, y: arenaRect.midY)
        emblem.strokeColor = themeColor.withAlphaComponent(0.15)
        emblem.lineWidth = 2
        floorLayer.addChild(emblem)

        let innerEmblem = SKShapeNode(circleOfRadius: 34)
        innerEmblem.position = CGPoint(x: arenaRect.midX, y: arenaRect.midY)
        innerEmblem.strokeColor = themeColor.withAlphaComponent(0.09)
        innerEmblem.lineWidth = 1.2
        floorLayer.addChild(innerEmblem)

        // Subtle ambient chapter motes (low-opacity background atmosphere that never competes with pickups)
        let moteTex = SpriteTextureFactory.shared.particleTexture()
        for i in 0..<6 {
            let mote = SKSpriteNode(texture: moteTex, size: CGSize(width: 10, height: 10))
            mote.color = themeColor
            mote.colorBlendFactor = 1.0
            mote.alpha = 0.16
            mote.zPosition = 2
            mote.position = CGPoint(
                x: arenaRect.minX + CGFloat(i + 1) * (arenaRect.width / 7.0),
                y: CGFloat.random(in: (arenaRect.minY + 40)...(arenaRect.maxY - 40))
            )
            let driftUp = SKAction.moveBy(x: CGFloat.random(in: -18...18), y: 28, duration: Double.random(in: 2.8...4.4))
            driftUp.timingMode = .easeInEaseOut
            let driftDown = driftUp.reversed()
            let pulse = SKAction.sequence([
                SKAction.fadeAlpha(to: 0.24, duration: 1.8),
                SKAction.fadeAlpha(to: 0.08, duration: 1.8)
            ])
            mote.run(SKAction.repeatForever(SKAction.group([
                SKAction.sequence([driftUp, driftDown]),
                pulse
            ])))
            floorLayer.addChild(mote)
        }

        // Exit portal (for classic50 / skyTower) with animated energy ring when active
        let portal = SKShapeNode(rectOf: CGSize(width: 78, height: 20), cornerRadius: 10)
        portal.position = CGPoint(x: arenaRect.midX, y: arenaRect.maxY - 12)
        portal.fillColor = themeColor.withAlphaComponent(0.28)
        portal.strokeColor = themeColor
        portal.lineWidth = 2.5
        portal.alpha = 0.25
        floorLayer.addChild(portal)
        self.portalNode = portal

        let pulseRing = SKShapeNode(rectOf: CGSize(width: 86, height: 26), cornerRadius: 13)
        pulseRing.position = portal.position
        pulseRing.fillColor = .clear
        pulseRing.strokeColor = UIColor(red: 0.32, green: 0.96, blue: 0.72, alpha: 0.85)
        pulseRing.lineWidth = 2.0
        pulseRing.alpha = 0
        floorLayer.addChild(pulseRing)
        self.portalPulseRing = pulseRing
    }

    private func setupModeRules() {
        switch config.mode {
        case .campaign:
            totalWaves = config.chapter.format == .timedSurvival ? 99 : config.chapter.totalWaves
        case .skyTower:
            totalWaves = 5
            if let mod = config.towerModifier {
                noHeartsModifier = mod.contains("无红心")
                fastEnemyModifier = mod.contains("移速")
                fastBulletModifier = mod.contains("弹幕加速")
            }
        case .pvpArena:
            totalWaves = 3
        case .sealBattle:
            totalWaves = 1
        case .goldCave:
            totalWaves = 10
        }
    }

    private func setupPlayer() {
        playerBaseMaxHP = config.playerStats.baseMaxHP
        playerMaxHP = playerBaseMaxHP
        playerHP = playerMaxHP

        let heroTpl = GameCatalog.heroTemplate(for: config.playerStats.activeHeroId)
        let tex = SpriteTextureFactory.shared.heroTexture(
            primaryHex: heroTpl.primaryColorHex,
            secondaryHex: heroTpl.secondaryColorHex,
            weapon: config.playerStats.weaponArchetype
        )
        playerNode = SKSpriteNode(texture: tex, size: CGSize(width: 44, height: 44))
        playerNode.position = CGPoint(x: arenaRect.midX, y: arenaRect.minY + 92)
        playerNode.zPosition = 20
        entityLayer.addChild(playerNode)

        // Target lock indicator
        targetLockRing = SKShapeNode(circleOfRadius: 24)
        targetLockRing.strokeColor = UIColor(red: 1, green: 0.32, blue: 0.32, alpha: 0.85)
        targetLockRing.lineWidth = 2.2
        targetLockRing.isHidden = true
        targetLockRing.zPosition = 5
        telegraphLayer.addChild(targetLockRing)

        // Shield indicator ring around player
        shieldRingNode = SKShapeNode(circleOfRadius: 26)
        shieldRingNode.strokeColor = UIColor(red: 0.40, green: 0.90, blue: 1.0, alpha: 0.85)
        shieldRingNode.fillColor = UIColor(red: 0.40, green: 0.90, blue: 1.0, alpha: 0.14)
        shieldRingNode.lineWidth = 2.5
        shieldRingNode.isHidden = true
        playerNode.addChild(shieldRingNode)
    }

    private func setupJoystickNodes() {
        joystickBaseNode = SKShapeNode(circleOfRadius: 48)
        joystickBaseNode.fillColor = UIColor.white.withAlphaComponent(0.10)
        joystickBaseNode.strokeColor = UIColor.white.withAlphaComponent(0.32)
        joystickBaseNode.lineWidth = 2
        joystickBaseNode.isHidden = true
        joystickBaseNode.zPosition = 100
        uiLayer.addChild(joystickBaseNode)

        joystickKnobNode = SKShapeNode(circleOfRadius: 20)
        joystickKnobNode.fillColor = UIColor(red: 1.0, green: 0.82, blue: 0.28, alpha: 0.78)
        joystickKnobNode.strokeColor = UIColor.white.withAlphaComponent(0.9)
        joystickKnobNode.lineWidth = 2
        joystickKnobNode.isHidden = true
        joystickKnobNode.zPosition = 101
        uiLayer.addChild(joystickKnobNode)
    }

    private func applyMetaPassivesAndRunes() {
        let stats = config.playerStats
        modifiers.attackSpeedBonus += stats.baseAttackSpeedBonus
        modifiers.dodgeRateBonus += stats.baseDodgeRate

        // Runes effects
        for rid in stats.activeRuneIds {
            switch rid {
            case "rn_enh_sharp_arrow": modifiers.mainWeaponDMGBonus += 0.12
            case "rn_enh_sawblade_circle": modifiers.circleDamageBonus += 0.18
            case "rn_enh_strike_edge": modifiers.strikeDamageBonus += 0.18
            case "rn_enh_sprite_bond": modifiers.spriteDamageBonus += 0.20
            case "rn_abi_frost_orb": addOrbitOrb(element: .ice)
            case "rn_abi_sprite_ally": addSpriteAlly(kind: "flame")
            case "rn_abi_frost_bolt": modifiers.hasBolt = true
            case "rn_bls_revive": modifiers.reviveCharges += 1
            case "rn_bls_guardian": shieldStacks = max(shieldStacks, 1)
            case "rn_bls_devil_pact": modifiers.underworldWarrior = true
            case "rn_etc_echo_arrow": modifiers.mainWeaponDMGBonus += 0.18
            case "rn_etc_pulsing_orb": modifiers.circleDamageBonus += 0.25
            default: break
            }
        }

        // Active & Resonance Hero passives
        let allHeroes = Set([stats.activeHeroId] + stats.resonanceHeroIds)
        if allHeroes.contains("hero_rolla") { modifiers.hasFreeze = true }
        if allHeroes.contains("hero_cleo") { modifiers.hasBlaze = true }
        if allHeroes.contains("hero_thor") { modifiers.hasBolt = true }
        if allHeroes.contains("hero_seraph") {
            modifiers.sacredProtection = true
            shieldStacks = max(shieldStacks, 1)
        }
        if allHeroes.contains("hero_alex") {
            modifiers.heartRecoveryMultiplier += 0.15
        }
        if allHeroes.contains("hero_wukong") {
            modifiers.assaultStrike = true
        }
    }

    // MARK: - External Controls from SwiftUI

    func setPausedByUI(_ paused: Bool) {
        isSimulationPaused = paused
        if paused {
            hitStopUntil = 0
            hitStopSlowScale = 1.0
        }
        DispatchQueue.main.async { self.hud.isPaused = paused }
    }

    func applyRuntimeSettings(shakeStrength: Double, reduceFlashing: Bool, reduceCameraMotion: Bool) {
        runtimeShakeStrength = min(1.0, max(0.0, shakeStrength))
        runtimeReduceFlashing = reduceFlashing
        runtimeReduceCameraMotion = reduceCameraMotion
        if reduceCameraMotion {
            cameraPanOffset = .zero
            cameraZoomOffset = 0
            cameraPivotNode.zRotation = 0
            cameraPivotNode.setScale(1.0)
        }
    }

    func toggleAutoBattle() {
        isAutoBattle.toggle()
        DispatchQueue.main.async { self.hud.isAutoBattle = self.isAutoBattle }
    }

    func cycleSpeedMultiplier() {
        let next = simulationSpeed < 1.5 ? 2.0 : (simulationSpeed < 2.5 ? 3.0 : 1.0)
        simulationSpeed = next
        DispatchQueue.main.async { self.hud.speedMultiplier = Int(next) }
    }

    func selectSkillFromOffer(_ skill: SkillDefinition, devilCostHP: Int?) {
        if let cost = devilCostHP, cost > 0 {
            playerMaxHP = max(120, playerMaxHP - Double(cost))
            playerHP = min(playerHP, playerMaxHP)
        }
        applySkill(skill)
        DispatchQueue.main.async {
            self.hud.pendingOffer = nil
        }
        if !pendingSkillQueue.isEmpty {
            let next = pendingSkillQueue.removeFirst()
            presentSkillOfferNow(next)
        } else {
            isSimulationPaused = false
        }
        syncHUDImmediate()
    }

    func declineDevilOffer() {
        DispatchQueue.main.async { self.hud.pendingOffer = nil }
        if !pendingSkillQueue.isEmpty {
            let next = pendingSkillQueue.removeFirst()
            presentSkillOfferNow(next)
        } else {
            isSimulationPaused = false
        }
    }

    func surrenderAndFinish() {
        finishBattle(victory: false)
    }

    // MARK: - Touch Handling (Floating Delta Joystick)

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isSimulationPaused, !battleEnded, config.mode != .pvpArena else { return }
        guard joystickTouch == nil, let touch = touches.first else { return }
        let loc = touch.location(in: self)
        joystickTouch = touch
        joystickOrigin = loc
        joystickBaseNode.position = loc
        joystickKnobNode.position = loc
        joystickBaseNode.isHidden = false
        joystickKnobNode.isHidden = false
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = joystickTouch, touches.contains(touch) else { return }
        let loc = touch.location(in: self)
        var dx = loc.x - joystickOrigin.x
        var dy = loc.y - joystickOrigin.y
        var dist = hypot(dx, dy)
        let deadzone: CGFloat = 8.0
        let maxR: CGFloat = 46.0
        let followThreshold: CGFloat = maxR * 1.35

        // Gentle dynamic joystick anchor follow so thumb repositioning mid-dodge never loses travel
        if dist > followThreshold {
            let excess = dist - followThreshold
            let nx = dx / dist
            let ny = dy / dist
            joystickOrigin.x += nx * excess * 0.65
            joystickOrigin.y += ny * excess * 0.65
            joystickBaseNode.position = joystickOrigin
            dx = loc.x - joystickOrigin.x
            dy = loc.y - joystickOrigin.y
            dist = hypot(dx, dy)
        }

        // Radial deadzone with smooth rescaling from 0 at deadzone edge + response curve (1.15)
        if dist <= deadzone {
            moveVector = .zero
            isMoving = false
            joystickKnobNode.position = joystickOrigin
        } else {
            let clamped = min(dist, maxR)
            let nx = dx / dist
            let ny = dy / dist
            joystickKnobNode.position = CGPoint(x: joystickOrigin.x + nx * clamped, y: joystickOrigin.y + ny * clamped)
            let linearRatio = min(1.0, (dist - deadzone) / (maxR - deadzone))
            let curvedSpeed = pow(linearRatio, 1.15)
            moveVector = CGVector(dx: nx * curvedSpeed, dy: ny * curvedSpeed)
            isMoving = true
            facingAngle = atan2(ny, nx)
            standStrongStacks = 0
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = joystickTouch, touches.contains(touch) else { return }
        resetJoystick()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = joystickTouch, touches.contains(touch) else { return }
        resetJoystick()
    }

    private func resetJoystick() {
        joystickTouch = nil
        moveVector = .zero
        isMoving = false
        joystickBaseNode.isHidden = true
        joystickKnobNode.isHidden = true
    }

    // MARK: - Main 60FPS Update Loop

    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        let rawDT = min(0.05, max(0.001, currentTime - lastUpdateTime))
        lastUpdateTime = currentTime

        // Real-time camera trauma decay & hit-stop deadline ALWAYS run on wall time, never frozen by hit-stop
        let wallNow = CACurrentMediaTime()
        if hitStopUntil > 0 && wallNow >= hitStopUntil {
            hitStopUntil = 0
            hitStopSlowScale = 1.0
        }
        updateCameraRig(realDT: rawDT)

        guard !isSimulationPaused, !battleEnded else { return }

        let activeTimeScale = (hitStopUntil > 0) ? hitStopSlowScale : 1.0
        let simDT = rawDT * activeTimeScale

        // Support 1x/2x/3x speed cleanly via sub-stepping
        let steps = Int(simulationSpeed)
        for _ in 0..<max(1, steps) {
            stepSimulation(dt: simDT)
            if battleEnded || isSimulationPaused { break }
        }

        hudSyncTimer += rawDT
        if hudSyncTimer >= 0.08 {
            hudSyncTimer = 0
            syncHUDImmediate()
        }
    }

    private func stepSimulation(dt: Double) {
        elapsedTime += dt
        invincibilityTimer = max(0, invincibilityTimer - dt)
        frenzyTimer = max(0, frenzyTimer - dt)
        armorShieldCooldown = max(0, armorShieldCooldown - dt)

        if comboDecayTimer > 0 {
            comboDecayTimer -= dt
            if comboDecayTimer <= 0 { comboCount = 0 }
        }
        if demonSlayerTimer > 0 {
            demonSlayerTimer -= dt
            if demonSlayerTimer <= 0 { demonSlayerStacks = 0 }
        }
        woundedWarriorTimer = max(0, woundedWarriorTimer - dt)

        // Mode-specific timed logic
        updateModeTimers(dt: dt)

        // Auto-Battle AI (PvP Arena or User Toggle)
        if isAutoBattle {
            runAutoBattleAI(dt: dt)
        }

        // Player Movement & Portal Check
        updatePlayerMovement(dt: dt)
        updatePlayerVisuals()

        // Main Weapon Stop-to-Shoot (or Moving Shoot with Weapon Enchantment!)
        updateMainWeaponCombat(dt: dt)

        // Sub-Weapons (Always Active Even While Moving!)
        updateOrbitOrbs(dt: dt)
        updateSubWeaponsAndAuras(dt: dt)
        updateSprites(dt: dt)
        updateFlamePatches(dt: dt)

        // Enemies & Projectiles & Drops & Interactive Terrain
        updateObstacles(dt: dt)
        updateEnemies(dt: dt)
        updateProjectiles(dt: dt)
        updateDrops(dt: dt)

        // Wave Completion Check
        checkWaveProgression(dt: dt)
    }

    // MARK: - Mode Timers (Timed Survival & Seal Battle)

    private func updateModeTimers(dt: Double) {
        if config.mode == .sealBattle {
            let maxDur = 120.0
            if elapsedTime >= maxDur {
                finishBattle(victory: true)
                return
            }
            if elapsedTime >= nextTimedSupplyMark && nextTimedSupplyMark <= 95 {
                nextTimedSupplyMark += 20
                queueSkillOffer(.valkyrie)
            }
        } else if config.mode == .campaign && config.chapter.format == .timedSurvival {
            let maxDur = Double(config.chapter.durationSeconds)
            if elapsedTime >= nextTimedSupplyMark && elapsedTime < maxDur - 10 {
                let isAngel = Int(nextTimedSupplyMark) % 60 == 0
                nextTimedSupplyMark += 30
                queueSkillOffer(isAngel ? .angel : .valkyrie)
            }
            if elapsedTime >= maxDur * 0.5 && !midBossSpawned {
                midBossSpawned = true
                spawnBoss(archetype: .bossTroll, scaleFactor: 0.9)
                showBanner("中期首领降临！")
            }
            if elapsedTime >= maxDur && !finalBossSpawned {
                finalBossSpawned = true
                spawnBoss(archetype: config.chapter.bossArchetype, scaleFactor: 1.25)
                showBanner("终极首领降临！击败它以通关！")
            }
            if !finalBossSpawned {
                timedSpawnTimer -= dt
                if timedSpawnTimer <= 0 && enemies.count < 16 {
                    timedSpawnTimer = max(1.6, 3.2 - elapsedTime / 140.0)
                    let count = 2 + Int(elapsedTime / 45.0)
                    for _ in 0..<min(5, count) {
                        spawnSingleMob(difficultyWave: max(1, Int(elapsedTime / 12.0) + 1))
                    }
                }
            }
        }

        // Timed shield regen (Sacred Protection)
        if modifiers.sacredProtection {
            timedShieldTimer += dt
            if timedShieldTimer >= 22 {
                timedShieldTimer = 0
                shieldStacks = min(4, shieldStacks + 1)
            }
        }
    }

    // MARK: - Auto-Battle AI (PvP & Optional Toggle)

    private func runAutoBattleAI(dt: Double) {
        // Dodge nearest incoming enemy projectile or kite nearest enemy
        var dodgeVec = CGVector.zero
        for proj in projectiles where !proj.isPlayer {
            let dx = playerNode.position.x - proj.node.position.x
            let dy = playerNode.position.y - proj.node.position.y
            let d = hypot(dx, dy)
            if d < 92 && d > 1 {
                // Strafe perpendicular to bullet
                let px = -proj.velocity.dy
                let py = proj.velocity.dx
                let len = max(1, hypot(px, py))
                let sign: CGFloat = (dx * px + dy * py) >= 0 ? 1 : -1
                dodgeVec.dx += (px / len) * sign * 1.4
                dodgeVec.dy += (py / len) * sign * 1.4
            }
        }

        if let nearest = findNearestEnemy(ignoreWalls: true) {
            let dx = playerNode.position.x - nearest.node.position.x
            let dy = playerNode.position.y - nearest.node.position.y
            let dist = hypot(dx, dy)
            let desiredMin: CGFloat = config.playerStats.weaponArchetype == .claws ? 75 : 145
            if dist < desiredMin && dist > 1 {
                dodgeVec.dx += dx / dist
                dodgeVec.dy += dy / dist
            } else if dist > 260 && config.playerStats.weaponArchetype == .claws {
                dodgeVec.dx -= dx / dist
                dodgeVec.dy -= dy / dist
            }
        } else if waveClearedWaitingPortal, let portal = portalNode {
            let dx = portal.position.x - playerNode.position.x
            let dy = portal.position.y - playerNode.position.y
            let d = max(1, hypot(dx, dy))
            dodgeVec = CGVector(dx: dx / d, dy: dy / d)
        }

        let len = hypot(dodgeVec.dx, dodgeVec.dy)
        if len > 0.25 {
            moveVector = CGVector(dx: dodgeVec.dx / len, dy: dodgeVec.dy / len)
            isMoving = true
            facingAngle = atan2(moveVector.dy, moveVector.dx)
        } else {
            moveVector = .zero
            isMoving = false
        }
    }

    // MARK: - Player Movement & Visuals

    private func updatePlayerMovement(dt: Double) {
        guard isMoving else { return }
        let speed = CGFloat(config.playerStats.baseMoveSpeed * max(0.55, 1.0 + modifiers.moveSpeedBonus))
        var nextPos = CGPoint(
            x: playerNode.position.x + moveVector.dx * speed * CGFloat(dt),
            y: playerNode.position.y + moveVector.dy * speed * CGFloat(dt)
        )

        let r: CGFloat = 18 * CGFloat(modifiers.sizeScale)
        nextPos.x = max(arenaRect.minX + r, min(arenaRect.maxX - r, nextPos.x))
        nextPos.y = max(arenaRect.minY + r, min(arenaRect.maxY - r, nextPos.y))

        // Resolve obstacle collision (stone, brick walls, water/moats, barrels block movement; spikes are walkable)
        for obs in obstacles where obs.kind.blocksGroundMovement {
            let expanded = obs.rect.insetBy(dx: -r, dy: -r)
            if expanded.contains(nextPos) {
                let tryX = CGPoint(x: nextPos.x, y: playerNode.position.y)
                let tryY = CGPoint(x: playerNode.position.x, y: nextPos.y)
                if !expanded.contains(tryX) {
                    nextPos = tryX
                } else if !expanded.contains(tryY) {
                    nextPos = tryY
                } else {
                    nextPos = playerNode.position
                }
            }
        }

        playerNode.position = nextPos

        // Fiery Path flame trail
        if modifiers.fieryPath {
            fieryPathTimer += dt
            if fieryPathTimer >= 0.26 {
                fieryPathTimer = 0
                spawnFlamePatch(at: playerNode.position)
            }
        }
    }

    private func updatePlayerVisuals() {
        if playerNode.action(forKey: "recoilPop") == nil && playerNode.action(forKey: "squashPop") == nil {
            playerNode.setScale(CGFloat(modifiers.sizeScale))
        }
        playerNode.zRotation = facingAngle - .pi / 2
        shieldRingNode.isHidden = shieldStacks <= 0 && invincibilityTimer <= 0
        if invincibilityTimer > 0 {
            shieldRingNode.strokeColor = UIColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 0.95)
            playerNode.alpha = 0.75 + 0.25 * sin(CGFloat(elapsedTime) * 28)
        } else {
            shieldRingNode.strokeColor = UIColor(red: 0.35, green: 0.88, blue: 1.0, alpha: 0.85)
            playerNode.alpha = 1.0
        }

        // Corrosive & Slow fields
        if modifiers.corrosiveField && corrosiveAuraNode == nil {
            let aura = SKShapeNode(circleOfRadius: 112)
            aura.strokeColor = UIColor(red: 0.56, green: 0.98, blue: 0.30, alpha: 0.65)
            aura.fillColor = UIColor(red: 0.45, green: 0.95, blue: 0.22, alpha: 0.10)
            aura.lineWidth = 2
            playerNode.addChild(aura)
            corrosiveAuraNode = aura
        }
        if modifiers.slowField && slowAuraNode == nil {
            let aura = SKShapeNode(circleOfRadius: 138)
            aura.strokeColor = UIColor(red: 0.42, green: 0.78, blue: 1.0, alpha: 0.45)
            aura.fillColor = UIColor(red: 0.42, green: 0.78, blue: 1.0, alpha: 0.06)
            aura.lineWidth = 1.5
            playerNode.addChild(aura)
            slowAuraNode = aura
        }
    }

    // MARK: - Main Weapon Stop-to-Shoot Engine

    private func updateMainWeaponCombat(dt: Double) {
        attackCooldown = max(0, attackCooldown - dt)

        let target = findNearestEnemy(ignoreWalls: modifiers.wallPiercing)
        if let t = target {
            targetLockRing.isHidden = false
            targetLockRing.position = t.node.position
            targetLockRing.zRotation += CGFloat(dt) * 2.4
        } else {
            targetLockRing.isHidden = true
        }

        // Core Archero 2 rule: stop to shoot, OR Weapon Enchantment allows shooting while moving!
        let canFireNow = (!isMoving || modifiers.weaponEnchantment)
        guard canFireNow, attackCooldown <= 0, let enemy = target else { return }

        let dx = enemy.node.position.x - playerNode.position.x
        let dy = enemy.node.position.y - playerNode.position.y
        let dist = hypot(dx, dy)
        let maxRange = CGFloat(modifiers.rangeLimit ?? config.playerStats.weaponArchetype.baseRange)
        guard dist <= maxRange else { return }

        let aimAngle = atan2(dy, dx)
        if !isMoving {
            facingAngle = aimAngle
        }

        // Dynamic Attack Speed & Stand Strong stacking
        var dynamicAS = 0.0
        if modifiers.standStrongEnabled && !isMoving {
            standStrongStacks = min(10, standStrongStacks + 1)
            dynamicAS += Double(standStrongStacks) * 0.15
        }
        if frenzyTimer > 0 { dynamicAS += 0.50 }
        if modifiers.perilousFervorEnabled && playerHP < playerMaxHP * 0.5 { dynamicAS += 0.30 }
        if config.playerStats.weaponArchetype == .beamStaff && comboCount >= 10 {
            dynamicAS += min(0.35, Double(comboCount / 10) * 0.08)
        }

        let interval = modifiers.effectiveAttackInterval(
            baseInterval: config.playerStats.weaponArchetype.baseAttackInterval,
            dynamicASBonus: dynamicAS
        )
        attackCooldown = interval

        // Fire Multishot Volleys!
        let volleys = max(1, modifiers.multishotVolleys)
        for v in 0..<volleys {
            let delay = Double(v) * 0.085
            if delay == 0 {
                fireSingleMainVolley(aimAngle: aimAngle, target: enemy)
            } else {
                run(SKAction.sequence([
                    SKAction.wait(forDuration: delay),
                    SKAction.run { [weak self] in
                        guard let self, !self.battleEnded else { return }
                        let freshTarget = self.findNearestEnemy(ignoreWalls: self.modifiers.wallPiercing) ?? enemy
                        let a = atan2(freshTarget.node.position.y - self.playerNode.position.y,
                                      freshTarget.node.position.x - self.playerNode.position.x)
                        self.fireSingleMainVolley(aimAngle: a, target: freshTarget)
                    }
                ]))
            }
        }
    }

    private func fireSingleMainVolley(aimAngle: CGFloat, target: EnemyEntity) {
        shotCounter += 1
        let archetype = config.playerStats.weaponArchetype

        // Play weapon sound
        switch archetype {
        case .beamStaff: SoundManager.shared.play(.shootBeam)
        case .crossbow: SoundManager.shared.play(.shootArrow)
        case .claws: SoundManager.shared.play(.shootClaw)
        }

        // Eased squash-and-stretch recoil bounce (restores cleanly to modifiers.sizeScale)
        let baseScale = CGFloat(modifiers.sizeScale)
        playerNode.removeAction(forKey: "recoilPop")
        let stretch = SKAction.scaleX(to: baseScale * 0.90, y: baseScale * 1.14, duration: 0.035)
        stretch.timingMode = .easeOut
        let settle = SKAction.scaleX(to: baseScale, y: baseScale, duration: 0.085)
        settle.timingMode = .easeOut
        playerNode.run(SKAction.sequence([stretch, settle]), withKey: "recoilPop")

        // Subtle directional muzzle flash spark
        let muzzlePos = CGPoint(
            x: playerNode.position.x + cos(aimAngle) * 22,
            y: playerNode.position.y + sin(aimAngle) * 22
        )
        let muzzleColor: UIColor = archetype == .beamStaff ? .cyan : (archetype == .claws ? .orange : .yellow)
        spawnPooledBurst(at: muzzlePos, count: 2, color: muzzleColor, speedRange: 30...75, baseSize: 6, duration: 0.12, directionAngle: aimAngle, spread: 0.5)

        // Assemble firing angles (Front, Diagonal, Rear)
        var spawnSpecs: [(angle: CGFloat, lateralOffset: CGFloat)] = []
        let fronts = max(1, modifiers.frontArrows)
        for i in 0..<fronts {
            let offset = (CGFloat(i) - CGFloat(fronts - 1) / 2.0) * 13.0
            spawnSpecs.append((aimAngle, offset))
        }
        if modifiers.diagonalPairs > 0 {
            for d in 1...modifiers.diagonalPairs {
                let spread = CGFloat(d) * 0.44
                spawnSpecs.append((aimAngle + spread, 0))
                spawnSpecs.append((aimAngle - spread, 0))
            }
        }
        for r in 0..<modifiers.rearArrows {
            let offset = (CGFloat(r) - CGFloat(modifiers.rearArrows - 1) / 2.0) * 11.0
            spawnSpecs.append((aimAngle + .pi, offset))
        }

        var activeElements = Set<ElementType>()
        if modifiers.hasBlaze { activeElements.insert(.fire) }
        if modifiers.hasBolt { activeElements.insert(.lightning) }
        if modifiers.hasFreeze { activeElements.insert(.ice) }
        if modifiers.hasVenom { activeElements.insert(.poison) }

        for spec in spawnSpecs {
            var angle = spec.angle
            if modifiers.swiftArrowDispersion {
                angle += CGFloat.random(in: -0.10...0.10)
            }
            spawnMainWeaponProjectile(angle: angle, lateralOffset: spec.lateralOffset, elements: activeElements)
        }

        // On-attack triggers: Assault Strike, Meteor Pursuit, Nyanja wind blade
        if modifiers.assaultStrike && Double.random(in: 0...1) < 0.34 {
            spawnFlyingSword(count: modifiers.twinStrike ? 2 : 1)
        }
        if modifiers.meteorPursuit && Double.random(in: 0...1) < 0.24 {
            let count = (modifiers.chainMeteors && Double.random(in: 0...1) < 0.65) ? 2 : 1
            for _ in 0..<count {
                spawnMeteor(at: target.node.position)
            }
        }
        if config.playerStats.activeRuneIds.contains("rn_abi_arrow_rain") && shotCounter % 5 == 0 {
            spawnMainWeaponProjectile(angle: aimAngle + 0.14, lateralOffset: 0, elements: activeElements)
            spawnMainWeaponProjectile(angle: aimAngle - 0.14, lateralOffset: 0, elements: activeElements)
        }
    }

    private func spawnMainWeaponProjectile(angle: CGFloat, lateralOffset: CGFloat, elements: Set<ElementType>) {
        let archetype = config.playerStats.weaponArchetype
        let perpX = -sin(angle) * lateralOffset
        let perpY = cos(angle) * lateralOffset
        let startPos = CGPoint(
            x: playerNode.position.x + cos(angle) * 20 + perpX,
            y: playerNode.position.y + sin(angle) * 20 + perpY
        )

        var style = "arrow"
        var color = UIColor(red: 1.0, green: 0.86, blue: 0.32, alpha: 1)
        var size = CGSize(width: 14, height: 28)
        var baseSpeed: CGFloat = 560
        var piercing = modifiers.piercing
        var explosiveRadius: CGFloat = 0
        var isMultiHitRing = false
        var multiHitRemaining = 1
        var dmgMult = 1.0

        switch archetype {
        case .beamStaff:
            style = "beam"
            color = config.playerStats.weaponSet == .oracle
                ? UIColor(red: 0.22, green: 0.90, blue: 1.0, alpha: 1)
                : UIColor(red: 0.45, green: 0.78, blue: 1.0, alpha: 1)
            size = CGSize(width: 13, height: 42)
            baseSpeed = 610
            piercing = true // Staff/Oracle Spear innate piercing!
            dmgMult = 1.08
        case .crossbow:
            style = "arrow"
            color = config.playerStats.weaponSet == .dragoon
                ? UIColor(red: 1.0, green: 0.46, blue: 0.18, alpha: 1)
                : UIColor(red: 1.0, green: 0.82, blue: 0.26, alpha: 1)
            size = CGSize(width: 15, height: 30)
            baseSpeed = 640
            explosiveRadius = config.playerStats.weaponSet == .dragoon ? 68 : 48
            dmgMult = 1.15
        case .claws:
            style = "claw"
            color = UIColor(red: 1.0, green: 0.78, blue: 0.22, alpha: 1)
            size = CGSize(width: 34, height: 20)
            baseSpeed = 520
            piercing = true
            dmgMult = 0.92
        }

        // Charged overrides (Energy Beam / Energy Ring / Charged Arrow)
        if modifiers.energyBeam {
            style = "beam"
            color = UIColor(red: 0.92, green: 0.35, blue: 1.0, alpha: 1)
            size = CGSize(width: 24, height: 74)
            piercing = true
            dmgMult = modifiers.chargedArrow ? 2.5 : 2.1
        } else if modifiers.energyRing {
            style = "ring"
            color = UIColor(red: 0.32, green: 0.95, blue: 0.85, alpha: 1)
            size = CGSize(width: 46, height: 46)
            baseSpeed = 300
            piercing = true
            isMultiHitRing = true
            multiHitRemaining = 6
            dmgMult = modifiers.chargedArrow ? 0.95 : 0.72
        } else if modifiers.chargedArrow {
            size = CGSize(width: size.width * 1.5, height: size.height * 1.45)
            piercing = true
            dmgMult *= 1.85
        }

        if modifiers.trackingEye {
            baseSpeed *= 0.68
        }
        if modifiers.swiftArrowDispersion {
            size = CGSize(width: size.width * 0.82, height: size.height * 0.82)
        }

        // Dynamic ATK bonuses
        let dynamicATK = currentDynamicATKBonus()
        let comboBonus = (archetype == .beamStaff) ? min(0.55, Double(comboCount) * 0.015) : 0.0
        let critRate = config.playerStats.baseCritRate + (frenzyTimer > 0 ? 0.30 : 0.0)
        let calc = modifiers.calculateMainWeaponDamage(
            baseATK: config.playerStats.baseATK * dmgMult,
            dynamicATKBonus: dynamicATK,
            distanceRatio: 0.5,
            isBoss: false,
            isVulnerable: false,
            critRate: critRate,
            critMultiplier: config.playerStats.baseCritMultiplier,
            comboBonus: comboBonus
        )

        if calc.isLightwing {
            color = UIColor(red: 1.0, green: 0.98, blue: 0.62, alpha: 1)
            size = CGSize(width: size.width * 1.25, height: size.height * 1.25)
        }

        let tex = SpriteTextureFactory.shared.projectileTexture(style: style, color: color, size: size)
        let node = SKSpriteNode(texture: tex, size: size)
        node.position = startPos
        node.zRotation = angle - .pi / 2
        node.zPosition = 25
        projectileLayer.addChild(node)

        let maxLife: Double = archetype == .claws ? 0.45 : (isMultiHitRing ? 2.4 : 1.7)
        let proj = ProjectileEntity(
            node: node,
            isPlayer: true,
            isSubWeapon: false,
            velocity: CGVector(dx: cos(angle) * baseSpeed, dy: sin(angle) * baseSpeed),
            speed: baseSpeed,
            damage: calc.damage,
            isCrit: calc.isCrit,
            isLightwing: calc.isLightwing,
            radius: max(10, size.width * 0.45),
            lifetime: maxLife,
            originPoint: startPos,
            piercing: piercing,
            wallPiercing: modifiers.wallPiercing || modifiers.chargedArrow || modifiers.energyBeam,
            wallBouncesLeft: modifiers.wallBounces,
            ricochetsLeft: modifiers.ricochetCount,
            splitOnHit: modifiers.splitShot,
            homing: modifiers.trackingEye,
            explosiveRadius: explosiveRadius,
            isMultiHitRing: isMultiHitRing,
            multiHitRemaining: multiHitRemaining,
            elements: elements
        )
        projectiles.append(proj)
    }

    private func currentDynamicATKBonus() -> Double {
        var bonus = 0.0
        if modifiers.standStrongEnabled { bonus += Double(min(9, standStrongStacks)) * 0.05 }
        if modifiers.demonSlayerEnabled { bonus += Double(demonSlayerStacks) * 0.10 }
        if modifiers.perilousFervorEnabled && playerHP < playerMaxHP * 0.5 { bonus += 0.30 }
        if woundedWarriorTimer > 0 { bonus += 0.50 }
        return bonus
    }

    // MARK: - Sub-Weapons: Circles, Strikes, Sprites, Meteors, Auras

    private func addOrbitOrb(element: ElementType, isVampiric: Bool = false, isBeam: Bool = false) {
        let color: UIColor
        if isVampiric { color = UIColor(red: 0.96, green: 0.18, blue: 0.32, alpha: 1) }
        else if isBeam { color = UIColor(red: 0.96, green: 0.78, blue: 0.22, alpha: 1) }
        else {
            switch element {
            case .fire: color = UIColor(red: 1.0, green: 0.42, blue: 0.15, alpha: 1)
            case .ice: color = UIColor(red: 0.32, green: 0.88, blue: 1.0, alpha: 1)
            case .lightning: color = UIColor(red: 0.55, green: 0.65, blue: 1.0, alpha: 1)
            case .poison: color = UIColor(red: 0.38, green: 0.94, blue: 0.35, alpha: 1)
            case .none: color = UIColor(red: 0.90, green: 0.94, blue: 1.0, alpha: 1)
            }
        }
        let tex = SpriteTextureFactory.shared.projectileTexture(style: "orb", color: color, size: CGSize(width: 24, height: 24))
        let node = SKSpriteNode(texture: tex, size: CGSize(width: 22, height: 22))
        node.zPosition = 26
        fxLayer.addChild(node)
        orbitOrbs.append(OrbitOrb(node: node, element: element, isVampiric: isVampiric, isBeam: isBeam, hitCooldowns: [:], beamTimer: 1.2))
    }

    private func updateOrbitOrbs(dt: Double) {
        guard !orbitOrbs.isEmpty else { return }
        let speedMult: CGFloat = config.playerStats.activeRuneIds.contains("rn_enh_sawblade_circle") ? 1.25 : 1.0
        orbitAngle += CGFloat(dt) * 3.1 * speedMult
        orbitPulsePhase += dt * 2.4

        let hasPulsing = config.playerStats.etchedRuneIds.contains("rn_etc_pulsing_orb")
        let radius: CGFloat = hasPulsing ? (68 + 38 * CGFloat(sin(orbitPulsePhase) * 0.5 + 0.5)) : 74

        let count = orbitOrbs.count
        for i in 0..<count {
            let a = orbitAngle + (CGFloat(i) / CGFloat(count)) * (.pi * 2)
            let pos = CGPoint(
                x: playerNode.position.x + cos(a) * radius,
                y: playerNode.position.y + sin(a) * radius
            )
            orbitOrbs[i].node.position = pos

            // Decay per-enemy hit cooldowns
            for (k, v) in orbitOrbs[i].hitCooldowns {
                let next = v - dt
                if next <= 0 { orbitOrbs[i].hitCooldowns.removeValue(forKey: k) }
                else { orbitOrbs[i].hitCooldowns[k] = next }
            }

            // Orb collision against enemies
            for enemy in enemies where enemy.hp > 0 {
                let key = ObjectIdentifier(enemy)
                guard orbitOrbs[i].hitCooldowns[key] == nil else { continue }
                let d = hypot(enemy.node.position.x - pos.x, enemy.node.position.y - pos.y)
                if d <= enemy.radius + 14 {
                    orbitOrbs[i].hitCooldowns[key] = 0.36
                    let dmg = modifiers.calculateSubSourceDamage(
                        baseATK: config.playerStats.baseATK,
                        sourceMultiplier: 1.25,
                        sourceSpecificBonus: modifiers.circleDamageBonus,
                        dynamicATKBonus: currentDynamicATKBonus(),
                        isVulnerable: enemy.vulnerableTimer > 0
                    )
                    applyDamage(to: enemy, amount: dmg, isCrit: false, element: orbitOrbs[i].element)
                    if orbitOrbs[i].isVampiric {
                        healPlayer(amount: playerMaxHP * 0.02)
                    }
                }
            }

            // Beam Circle periodic laser shot
            if orbitOrbs[i].isBeam {
                orbitOrbs[i].beamTimer -= dt
                if orbitOrbs[i].beamTimer <= 0, let target = findNearestEnemy(ignoreWalls: true) {
                    orbitOrbs[i].beamTimer = 1.65
                    drawLaserFlash(from: pos, to: target.node.position, color: .yellow)
                    let dmg = modifiers.calculateSubSourceDamage(
                        baseATK: config.playerStats.baseATK,
                        sourceMultiplier: 1.0,
                        sourceSpecificBonus: modifiers.circleDamageBonus,
                        dynamicATKBonus: currentDynamicATKBonus(),
                        isVulnerable: target.vulnerableTimer > 0
                    )
                    applyDamage(to: target, amount: dmg, isCrit: false, element: .lightning)
                }
            }
        }

        // Circle Web Legendary laser lines connecting orbs!
        if modifiers.circleWeb && orbitOrbs.count >= 2 {
            if circleWebNode == nil {
                let web = SKShapeNode()
                web.strokeColor = UIColor(red: 0.32, green: 0.96, blue: 1.0, alpha: 0.72)
                web.lineWidth = 3.0
                web.zPosition = 24
                fxLayer.addChild(web)
                circleWebNode = web
            }
            let path = CGMutablePath()
            path.move(to: orbitOrbs[0].node.position)
            for i in 1..<orbitOrbs.count {
                path.addLine(to: orbitOrbs[i].node.position)
            }
            path.closeSubpath()
            circleWebNode?.path = path
        }
    }

    private func addSpriteAlly(kind: String) {
        let color: UIColor
        switch kind {
        case "flame": color = .orange
        case "ice": color = .cyan
        case "lightning": color = UIColor(red: 0.55, green: 0.65, blue: 1.0, alpha: 1)
        case "bomb": color = UIColor(red: 1.0, green: 0.35, blue: 0.35, alpha: 1)
        case "laser": color = UIColor(red: 0.90, green: 0.35, blue: 1.0, alpha: 1)
        case "king": color = UIColor(red: 1.0, green: 0.82, blue: 0.16, alpha: 1)
        default: color = .green
        }
        let sz: CGFloat = kind == "king" ? 28 : 20
        let tex = SpriteTextureFactory.shared.projectileTexture(style: "orb", color: color, size: CGSize(width: sz, height: sz))
        let node = SKSpriteNode(texture: tex, size: CGSize(width: sz, height: sz))
        node.zPosition = 27
        fxLayer.addChild(node)
        let offset = CGFloat(spriteAllies.count) * 1.3
        spriteAllies.append(SpriteAlly(kind: kind, node: node, cooldown: 0.6, angleOffset: offset))
    }

    private func updateSprites(dt: Double) {
        guard !spriteAllies.isEmpty else { return }
        let hasAwe = config.playerStats.etchedRuneIds.contains("rn_etc_sprite_awe")

        for i in 0..<spriteAllies.count {
            let a = CGFloat(elapsedTime * 1.4) + spriteAllies[i].angleOffset
            let targetPos = CGPoint(
                x: playerNode.position.x + cos(a) * 44,
                y: playerNode.position.y + sin(a) * 44
            )
            spriteAllies[i].node.position = targetPos
            spriteAllies[i].cooldown -= dt

            guard spriteAllies[i].cooldown <= 0, let enemy = findNearestEnemy(ignoreWalls: true) else { continue }
            let speedFactor = 1.0 + modifiers.spriteSpeedBonus
            let kind = spriteAllies[i].kind
            spriteAllies[i].cooldown = (kind == "king" ? 0.95 : 1.15) / speedFactor

            let dmgMult: Double = kind == "king" ? 1.45 : (kind == "laser" ? 1.1 : 0.65)
            let dmg = modifiers.calculateSubSourceDamage(
                baseATK: config.playerStats.baseATK,
                sourceMultiplier: dmgMult,
                sourceSpecificBonus: modifiers.spriteDamageBonus,
                dynamicATKBonus: currentDynamicATKBonus(),
                isVulnerable: enemy.vulnerableTimer > 0
            )

            if kind == "king" || kind == "laser" {
                let c: UIColor = kind == "king" ? .yellow : .magenta
                drawLaserFlash(from: targetPos, to: enemy.node.position, color: c)
                applyDamage(to: enemy, amount: dmg, isCrit: kind == "king", element: .none)
                if hasAwe { enemy.spriteAweTimer = 3.0 }
            } else {
                let elem: ElementType
                switch kind {
                case "flame": elem = .fire
                case "ice": elem = .ice
                case "lightning": elem = .lightning
                default: elem = .none
                }
                let angle = atan2(enemy.node.position.y - targetPos.y, enemy.node.position.x - targetPos.x)
                let col: UIColor = kind == "bomb" ? .red : UIColor(elem.color)
                let tex = SpriteTextureFactory.shared.projectileTexture(style: "orb", color: col, size: CGSize(width: 14, height: 14))
                let pNode = SKSpriteNode(texture: tex, size: CGSize(width: 14, height: 14))
                pNode.position = targetPos
                pNode.zPosition = 25
                projectileLayer.addChild(pNode)
                let proj = ProjectileEntity(
                    node: pNode, isPlayer: true, isSubWeapon: true,
                    velocity: CGVector(dx: cos(angle) * 440, dy: sin(angle) * 440),
                    speed: 440, damage: dmg, isCrit: false, isLightwing: false,
                    radius: 9, lifetime: 1.5, originPoint: targetPos,
                    piercing: false, wallPiercing: true, wallBouncesLeft: 0, ricochetsLeft: 0,
                    splitOnHit: false, homing: true, explosiveRadius: kind == "bomb" ? 56 : 0,
                    isMultiHitRing: false, multiHitRemaining: 1,
                    elements: elem == .none ? [] : [elem]
                )
                projectiles.append(proj)
                if hasAwe { enemy.spriteAweTimer = 3.0 }
            }
        }
    }

    private func spawnFlyingSword(count: Int) {
        guard !enemies.isEmpty else { return }
        SoundManager.shared.play(.swordStrike)
        let hasSplitEtched = config.playerStats.etchedRuneIds.contains("rn_etc_strike_split")

        var elemSet: Set<ElementType> = []
        if modifiers.magicStrike {
            if modifiers.hasBlaze { elemSet.insert(.fire) }
            if modifiers.hasBolt { elemSet.insert(.lightning) }
            if modifiers.hasFreeze { elemSet.insert(.ice) }
            if modifiers.hasVenom { elemSet.insert(.poison) }
        }

        for i in 0..<count {
            guard let target = enemies.randomElement() else { break }
            let offsetA = CGFloat(i) * 0.55 - 0.5
            let spawnPos = CGPoint(
                x: playerNode.position.x + cos(offsetA) * 36,
                y: playerNode.position.y + sin(offsetA) * 36
            )

            if modifiers.beamStrike {
                drawLaserFlash(from: spawnPos, to: target.node.position, color: .cyan)
                let dmg = modifiers.calculateSubSourceDamage(
                    baseATK: config.playerStats.baseATK,
                    sourceMultiplier: 1.45,
                    sourceSpecificBonus: modifiers.strikeDamageBonus,
                    dynamicATKBonus: currentDynamicATKBonus(),
                    isVulnerable: target.vulnerableTimer > 0
                )
                applyDamage(to: target, amount: dmg, isCrit: false, element: elemSet.first ?? .none)
                continue
            }

            let angle = atan2(target.node.position.y - spawnPos.y, target.node.position.x - spawnPos.x)
            let tex = SpriteTextureFactory.shared.projectileTexture(
                style: "sword",
                color: UIColor(red: 0.48, green: 0.88, blue: 1.0, alpha: 1),
                size: CGSize(width: 14, height: 34)
            )
            let node = SKSpriteNode(texture: tex, size: CGSize(width: 14, height: 34))
            node.position = spawnPos
            node.zRotation = angle - .pi / 2
            node.zPosition = 26
            projectileLayer.addChild(node)

            let dmg = modifiers.calculateSubSourceDamage(
                baseATK: config.playerStats.baseATK,
                sourceMultiplier: 0.85,
                sourceSpecificBonus: modifiers.strikeDamageBonus,
                dynamicATKBonus: currentDynamicATKBonus(),
                isVulnerable: false
            )
            let proj = ProjectileEntity(
                node: node, isPlayer: true, isSubWeapon: true,
                velocity: CGVector(dx: cos(angle) * 580, dy: sin(angle) * 580),
                speed: 580, damage: dmg, isCrit: false, isLightwing: false,
                radius: 12, lifetime: 1.6, originPoint: spawnPos,
                piercing: config.playerStats.activeRuneIds.contains("rn_enh_strike_edge"),
                wallPiercing: true, wallBouncesLeft: 0, ricochetsLeft: 0,
                splitOnHit: false, homing: true, explosiveRadius: 0,
                isMultiHitRing: false, multiHitRemaining: 1, elements: elemSet
            )
            proj.splitMiniStrike = hasSplitEtched
            projectiles.append(proj)
        }
    }

    private func spawnMeteor(at targetPos: CGPoint, isMini: Bool = false) {
        let elements: [ElementType] = [.fire, .ice, .lightning, .poison]
        let elem = elements.randomElement()!
        let radius: CGFloat = isMini ? 42 : (modifiers.superMeteor ? 96 : 64)

        // Telegraph warning ring & falling meteor streak
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.position = targetPos
        ring.strokeColor = UIColor(elem.color).withAlphaComponent(0.9)
        ring.fillColor = UIColor(elem.color).withAlphaComponent(0.18)
        ring.lineWidth = 2.5
        ring.zPosition = 18
        fxLayer.addChild(ring)

        let rock = SKShapeNode(circleOfRadius: isMini ? 10 : 18)
        rock.fillColor = UIColor(elem.color)
        rock.strokeColor = .white
        rock.lineWidth = 2
        rock.position = CGPoint(x: targetPos.x + 65, y: targetPos.y + 180)
        rock.zPosition = 35
        fxLayer.addChild(rock)

        rock.run(SKAction.sequence([
            SKAction.move(to: targetPos, duration: 0.28),
            SKAction.run { [weak self] in
                guard let self, !self.battleEnded else { return }
                SoundManager.shared.play(.explosion)
                self.shakeCamera(intensity: isMini ? 2 : 5)
                let mult = isMini ? 0.65 : (self.modifiers.superMeteor ? 2.1 : 1.25)
                for enemy in self.enemies where enemy.hp > 0 {
                    let d = hypot(enemy.node.position.x - targetPos.x, enemy.node.position.y - targetPos.y)
                    if d <= radius + enemy.radius {
                        let dmg = self.modifiers.calculateSubSourceDamage(
                            baseATK: self.config.playerStats.baseATK,
                            sourceMultiplier: mult,
                            sourceSpecificBonus: self.config.playerStats.activeRuneIds.contains("rn_enh_meteor_core") ? 0.20 : 0.0,
                            dynamicATKBonus: self.currentDynamicATKBonus(),
                            isVulnerable: enemy.vulnerableTimer > 0
                        )
                        self.applyDamage(to: enemy, amount: dmg, isCrit: false, element: elem)
                    }
                }
                if !isMini && self.config.playerStats.etchedRuneIds.contains("rn_etc_meteor_split") {
                    for _ in 0..<2 {
                        let off = CGPoint(x: targetPos.x + CGFloat.random(in: -55...55),
                                          y: targetPos.y + CGFloat.random(in: -55...55))
                        self.spawnMeteor(at: off, isMini: true)
                    }
                }
            },
            SKAction.removeFromParent()
        ]))
        ring.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.30),
            SKAction.fadeOut(withDuration: 0.18),
            SKAction.removeFromParent()
        ]))
    }

    private func updateSubWeaponsAndAuras(dt: Double) {
        // Instant Strike
        if modifiers.instantStrike {
            instantStrikeTimer += dt
            if instantStrikeTimer >= 1.5 {
                instantStrikeTimer = 0
                spawnFlyingSword(count: modifiers.twinStrike ? 2 : 1)
            }
        }

        // Beam Strike Legendary
        if modifiers.beamStrike {
            beamStrikeTimer += dt
            if beamStrikeTimer >= 2.5 {
                beamStrikeTimer = 0
                spawnFlyingSword(count: modifiers.twinStrike ? 2 : 1)
            }
        }

        // Ability Rune: Sword Summon
        if config.playerStats.activeRuneIds.contains("rn_abi_sword_summon") {
            runeStrikeTimer += dt
            if runeStrikeTimer >= 2.6 {
                runeStrikeTimer = 0
                spawnFlyingSword(count: modifiers.twinStrike ? 2 : 1)
            }
        }

        // Super Meteor Legendary
        if modifiers.superMeteor {
            superMeteorTimer += dt
            if superMeteorTimer >= 3.5, let target = enemies.randomElement() {
                superMeteorTimer = 0
                spawnMeteor(at: target.node.position)
            }
        }

        // Etched Rune: Elemental Domain
        if config.playerStats.etchedRuneIds.contains("rn_etc_element_domain") {
            elementDomainTimer += dt
            if elementDomainTimer >= 5.0 {
                elementDomainTimer = 0
                for enemy in enemies where enemy.hp > 0 {
                    if hypot(enemy.node.position.x - playerNode.position.x, enemy.node.position.y - playerNode.position.y) < 160 {
                        let dmg = config.playerStats.baseATK * 0.9
                        applyDamage(to: enemy, amount: dmg, isCrit: false, element: [.fire, .ice, .lightning, .poison].randomElement()!)
                    }
                }
            }
        }

        // Corrosive Field Legendary
        if modifiers.corrosiveField {
            if Int(elapsedTime * 10) % 3 == 0 {
                for enemy in enemies where enemy.hp > 0 {
                    let d = hypot(enemy.node.position.x - playerNode.position.x, enemy.node.position.y - playerNode.position.y)
                    if d <= 115 + enemy.radius {
                        enemy.vulnerableTimer = 1.2
                        if Double.random(in: 0...1) < 0.28 {
                            let dmg = config.playerStats.baseATK * 0.45
                            applyDamage(to: enemy, amount: dmg, isCrit: false, element: .poison)
                        }
                    }
                }
            }
        }

        // Cloudfooted periodic knockback gust
        if modifiers.cloudfooted {
            cloudfootedTimer += dt
            if cloudfootedTimer >= 3.0 {
                cloudfootedTimer = 0
                let wave = SKShapeNode(circleOfRadius: 24)
                wave.position = playerNode.position
                wave.strokeColor = UIColor.white.withAlphaComponent(0.75)
                wave.lineWidth = 3
                fxLayer.addChild(wave)
                wave.run(SKAction.sequence([
                    SKAction.group([SKAction.scale(to: 5.2, duration: 0.28), SKAction.fadeOut(withDuration: 0.28)]),
                    SKAction.removeFromParent()
                ]))
                for enemy in enemies where enemy.hp > 0 {
                    let dx = enemy.node.position.x - playerNode.position.x
                    let dy = enemy.node.position.y - playerNode.position.y
                    let d = max(1, hypot(dx, dy))
                    if d < 130 {
                        enemy.node.position.x = max(arenaRect.minX + 20, min(arenaRect.maxX - 20, enemy.node.position.x + (dx / d) * 38))
                        enemy.node.position.y = max(arenaRect.minY + 20, min(arenaRect.maxY - 20, enemy.node.position.y + (dy / d) * 38))
                        applyDamage(to: enemy, amount: config.playerStats.baseATK * 0.5, isCrit: false, element: .none)
                    }
                }
            }
        }

        // Potion spawns on floor
        if !modifiers.potionTypes.isEmpty && !enemies.isEmpty {
            potionSpawnTimer -= dt
            if potionSpawnTimer <= 0 {
                potionSpawnTimer = modifiers.abundantPotions ? 5.5 : 8.5
                if let kind = modifiers.potionTypes.randomElement() {
                    let pos = CGPoint(
                        x: CGFloat.random(in: (arenaRect.minX + 42)...(arenaRect.maxX - 42)),
                        y: CGFloat.random(in: (arenaRect.minY + 50)...(arenaRect.maxY - 60))
                    )
                    spawnDrop(kind: kind, value: 1, at: pos)
                }
            }
        }

        // Perilous Recovery
        if modifiers.perilousRecovery && playerHP < playerMaxHP * 0.30 {
            perilousRecoveryTimer += dt
            if perilousRecoveryTimer >= 1.5 {
                perilousRecoveryTimer = 0
                healPlayer(amount: playerMaxHP * 0.05)
            }
        }
    }

    private func spawnFlamePatch(at pos: CGPoint) {
        let patch = SKShapeNode(circleOfRadius: 18)
        patch.position = pos
        patch.fillColor = UIColor(red: 1.0, green: 0.42, blue: 0.12, alpha: 0.42)
        patch.strokeColor = UIColor.orange.withAlphaComponent(0.7)
        patch.lineWidth = 1.5
        patch.zPosition = 8
        telegraphLayer.addChild(patch)
        flamePatches.append(FlamePatch(node: patch, position: pos, lifetime: 2.6, tickTimer: 0.25))
    }

    private func updateFlamePatches(dt: Double) {
        for i in stride(from: flamePatches.count - 1, through: 0, by: -1) {
            flamePatches[i].lifetime -= dt
            flamePatches[i].tickTimer -= dt
            if flamePatches[i].tickTimer <= 0 {
                flamePatches[i].tickTimer = 0.35
                let pos = flamePatches[i].position
                for enemy in enemies where enemy.hp > 0 {
                    if hypot(enemy.node.position.x - pos.x, enemy.node.position.y - pos.y) <= enemy.radius + 20 {
                        applyDamage(to: enemy, amount: config.playerStats.baseATK * 0.55, isCrit: false, element: .fire)
                    }
                }
            }
            if flamePatches[i].lifetime <= 0 {
                flamePatches[i].node.removeFromParent()
                flamePatches.remove(at: i)
            }
        }
    }

    // MARK: - Enemy AI, Telegraphs & Boss Patterns

    private func updateEnemies(dt: Double) {
        for i in stride(from: enemies.count - 1, through: 0, by: -1) {
            let e = enemies[i]
            if e.hp <= 0 { continue }

            // Hit flash decay
            if e.hitFlashTimer > 0 {
                e.hitFlashTimer -= dt
                if e.hitFlashTimer <= 0 {
                    e.node.colorBlendFactor = e.freezeTimer > 0 ? 0.55 : 0.0
                }
            }

            // Exponentially damped knockback impulse (game-feel + physics stability)
            if abs(e.knockbackVelocity.dx) > 1 || abs(e.knockbackVelocity.dy) > 1 {
                moveEnemy(e, dx: e.knockbackVelocity.dx * CGFloat(dt), dy: e.knockbackVelocity.dy * CGFloat(dt))
                let decay = CGFloat(exp(-14.0 * dt))
                e.knockbackVelocity.dx *= decay
                e.knockbackVelocity.dy *= decay
            } else {
                e.knockbackVelocity = .zero
            }

            // Status Effect DoTs
            e.vulnerableTimer = max(0, e.vulnerableTimer - dt)
            e.spriteAweTimer = max(0, e.spriteAweTimer - dt)
            e.freezeImmunityTimer = max(0, e.freezeImmunityTimer - dt)
            e.poisonHitCooldown = max(0, e.poisonHitCooldown - dt)

            if e.burnTimer > 0 {
                e.burnTimer -= dt
                e.burnTickTimer -= dt
                if e.burnTickTimer <= 0 {
                    e.burnTickTimer = modifiers.superBlaze ? 0.14 : 0.25
                    applyRawDamage(to: e, amount: e.burnDPS, color: UIColor(ElementType.fire.color), isCrit: false)
                }
            }
            if e.poisonActive {
                e.poisonTickTimer -= dt
                if e.poisonTickTimer <= 0 {
                    e.poisonTickTimer = 0.85
                    var dmg = e.poisonDPS
                    if modifiers.superVenom && Double.random(in: 0...1) < 0.18 { dmg *= 3.0 }
                    applyRawDamage(to: e, amount: dmg, color: UIColor(ElementType.poison.color), isCrit: false)
                }
            }

            if e.hp <= 0 { continue }

            // Frozen stun
            if e.freezeTimer > 0 {
                e.freezeTimer -= dt
                e.node.color = .cyan
                e.node.colorBlendFactor = 0.55
                if e.freezeTimer <= 0 {
                    e.node.colorBlendFactor = 0
                    if e.superFreezePending {
                        e.superFreezePending = false
                        applyRawDamage(to: e, amount: config.playerStats.baseATK, color: .cyan, isCrit: false)
                    }
                }
                continue
            }

            // Slow field speed factor
            let distToPlayer = hypot(playerNode.position.x - e.node.position.x, playerNode.position.y - e.node.position.y)
            let slowFactor: CGFloat = (modifiers.slowField && distToPlayer < 145) ? 0.58 : 1.0
            let modSpeed: CGFloat = fastEnemyModifier ? 1.2 : 1.0

            let dx = playerNode.position.x - e.node.position.x
            let dy = playerNode.position.y - e.node.position.y
            let d = max(1, distToPlayer)

            // Soft neighbor separation so mobs fan out instead of stacking onto one pixel (game-ai)
            var sepX: CGFloat = 0
            var sepY: CGFloat = 0
            if !e.isBoss && e.archetype != .turretPlant {
                let minSep: CGFloat = e.radius * 2.05
                let minSepSq = minSep * minSep
                for other in enemies where other.id != e.id && other.hp > 0 {
                    let ox = e.node.position.x - other.node.position.x
                    let oy = e.node.position.y - other.node.position.y
                    let dSq = ox * ox + oy * oy
                    if dSq > 0.01 && dSq < minSepSq {
                        let dLen = sqrt(dSq)
                        let push = (minSep - dLen) / minSep
                        sepX += (ox / dLen) * push * 88 * CGFloat(dt)
                        sepY += (oy / dLen) * push * 88 * CGFloat(dt)
                    }
                }
            }

            // Movement & Attack by Archetype (with anticipation telegraph for ranged enemies)
            e.aiTimer -= dt
            switch e.archetype {
            case .slimeRusher, .batSwarm, .bomberImp:
                let spd = e.moveSpeed * slowFactor * modSpeed
                moveEnemy(e, dx: (dx / d) * spd * CGFloat(dt) + sepX, dy: (dy / d) * spd * CGFloat(dt) + sepY)

            case .skeletonArcher, .fireMage:
                if e.isWindingUp {
                    e.windupTimer -= dt
                    if e.windupTimer <= 0 {
                        e.isWindingUp = false
                        e.node.colorBlendFactor = e.freezeTimer > 0 ? 0.55 : 0.0
                        let baseA = e.pendingAttackAngle
                        if e.archetype == .skeletonArcher {
                            spawnEnemyProjectile(from: e.node.position, angle: baseA, speed: 245, damage: e.contactDamage, color: .red)
                        } else {
                            for spread in [-0.28, 0.0, 0.28] {
                                spawnEnemyProjectile(from: e.node.position, angle: baseA + CGFloat(spread), speed: 225, damage: e.contactDamage, color: .orange)
                            }
                        }
                    }
                } else {
                    if distToPlayer > 180 {
                        let spd = e.moveSpeed * slowFactor * modSpeed
                        moveEnemy(e, dx: (dx / d) * spd * CGFloat(dt) + sepX, dy: (dy / d) * spd * CGFloat(dt) + sepY)
                    } else if abs(sepX) > 0.01 || abs(sepY) > 0.01 {
                        moveEnemy(e, dx: sepX, dy: sepY)
                    }
                    if e.aiTimer <= 0 {
                        e.aiTimer = e.archetype == .skeletonArcher ? 2.15 : 2.55
                        e.isWindingUp = true
                        e.windupTimer = 0.22
                        e.pendingAttackAngle = atan2(dy, dx)
                        e.node.color = .yellow
                        e.node.colorBlendFactor = runtimeReduceFlashing ? 0.25 : 0.55
                        popNodeScale(e.node, sx: 1.16, sy: 0.86, duration: 0.20)
                    }
                }

            case .stoneGolem:
                let spd = e.moveSpeed * slowFactor * modSpeed
                moveEnemy(e, dx: (dx / d) * spd * CGFloat(dt) + sepX, dy: (dy / d) * spd * CGFloat(dt) + sepY)
                if e.isWindingUp {
                    e.windupTimer -= dt
                    if e.windupTimer <= 0 {
                        e.isWindingUp = false
                        e.node.colorBlendFactor = e.freezeTimer > 0 ? 0.55 : 0.0
                        for k in 0..<6 {
                            let a = CGFloat(k) * (.pi / 3)
                            spawnEnemyProjectile(from: e.node.position, angle: a, speed: 185, damage: e.contactDamage, color: .orange)
                        }
                    }
                } else if e.aiTimer <= 0 {
                    e.aiTimer = 3.2
                    e.isWindingUp = true
                    e.windupTimer = 0.26
                    e.node.color = .orange
                    e.node.colorBlendFactor = runtimeReduceFlashing ? 0.25 : 0.55
                    popNodeScale(e.node, sx: 1.22, sy: 0.82, duration: 0.24)
                }

            case .turretPlant:
                if e.aiTimer <= 0 {
                    e.aiTimer = 1.9
                    e.phaseCounter += 1
                    let rot = CGFloat(e.phaseCounter) * 0.4
                    popNodeScale(e.node, sx: 1.18, sy: 0.88, duration: 0.14)
                    for k in 0..<4 {
                        let a = rot + CGFloat(k) * (.pi / 2)
                        spawnEnemyProjectile(from: e.node.position, angle: a, speed: 215, damage: e.contactDamage, color: .magenta)
                    }
                }

            case .bossTroll, .bossNecromancer, .bossInferno, .bossFrostWyrm, .bossVoidAngel,
                 .bossHydra, .bossStormTitan, .bossCrimsonLord:
                updateBossAI(e, dx: dx, dy: dy, dist: d, dt: dt, slowFactor: slowFactor)
            }

            // Contact Damage against Player
            if distToPlayer <= e.radius + 17 * CGFloat(modifiers.sizeScale) {
                damagePlayer(amount: e.contactDamage)
            }
        }
    }

    private func updateBossAI(_ boss: EnemyEntity, dx: CGFloat, dy: CGFloat, dist: CGFloat, dt: Double, slowFactor: CGFloat) {
        if boss.isPvPOpponent {
            // PvP Opponent Hero AI (kites + fires player-like volleys!)
            let desired: CGFloat = 155
            let spd = boss.moveSpeed * slowFactor
            if dist < desired {
                moveEnemy(boss, dx: -(dx / dist) * spd * CGFloat(dt), dy: -(dy / dist) * spd * CGFloat(dt))
            } else {
                // Strafe orbit
                moveEnemy(boss, dx: (-dy / dist) * spd * 0.7 * CGFloat(dt), dy: (dx / dist) * spd * 0.7 * CGFloat(dt))
            }
            if boss.aiTimer <= 0 {
                boss.aiTimer = 0.78
                let baseA = atan2(dy, dx)
                for s in [-0.24, 0.0, 0.24] {
                    spawnEnemyProjectile(from: boss.node.position, angle: baseA + CGFloat(s), speed: 340, damage: boss.contactDamage * 0.8, color: .systemPink)
                }
            }
            return
        }

        // Boss slow chase between patterns
        let spd = boss.moveSpeed * slowFactor
        if dist > 95 {
            moveEnemy(boss, dx: (dx / dist) * spd * CGFloat(dt), dy: (dy / dist) * spd * CGFloat(dt))
        }

        if boss.aiTimer <= 0 {
            boss.phaseCounter += 1
            let phase = boss.phaseCounter % 3
            let baseA = atan2(dy, dx)

            switch phase {
            case 0:
                // Telegraph aimed burst
                boss.aiTimer = 2.15
                showLaserTelegraph(from: boss.node.position, angle: baseA, length: 340) { [weak self] in
                    guard let self, boss.hp > 0, !self.battleEnded else { return }
                    let fan: Int
                    let boltColor: UIColor
                    switch boss.archetype {
                    case .bossFrostWyrm: fan = 7; boltColor = .cyan
                    case .bossHydra: fan = 7; boltColor = .systemTeal
                    case .bossStormTitan: fan = 6; boltColor = .systemYellow
                    case .bossCrimsonLord: fan = 8; boltColor = .systemPink
                    default: fan = 5; boltColor = .red
                    }
                    for i in 0..<fan {
                        let a = baseA + (CGFloat(i) - CGFloat(fan - 1) / 2.0) * 0.17
                        self.spawnEnemyProjectile(from: boss.node.position, angle: a, speed: 275, damage: boss.contactDamage, color: boltColor)
                    }
                }
            case 1:
                // Radial bullet-hell ring
                boss.aiTimer = 2.35
                let ringCount: Int
                let ringColor: UIColor
                switch boss.archetype {
                case .bossVoidAngel, .bossCrimsonLord: ringCount = 14; ringColor = .magenta
                case .bossHydra: ringCount = 12; ringColor = .cyan
                case .bossStormTitan: ringCount = 12; ringColor = .yellow
                default: ringCount = 10; ringColor = .magenta
                }
                let offset = CGFloat(boss.phaseCounter) * 0.25
                for k in 0..<ringCount {
                    let a = offset + (CGFloat(k) / CGFloat(ringCount)) * (.pi * 2)
                    spawnEnemyProjectile(from: boss.node.position, angle: a, speed: 205, damage: boss.contactDamage * 0.9, color: ringColor)
                }
            default:
                // Targeted AoE Slam / Meteor Volley with expanding timing fill cue (game-visuals + roguelike fairness)
                boss.aiTimer = 2.6
                let targetPt = playerNode.position
                let warn = SKShapeNode(circleOfRadius: 56)
                warn.position = targetPt
                warn.strokeColor = UIColor.red.withAlphaComponent(0.95)
                warn.fillColor = UIColor.red.withAlphaComponent(0.14)
                warn.lineWidth = 2.5
                telegraphLayer.addChild(warn)

                let fillRing = SKShapeNode(circleOfRadius: 56)
                fillRing.fillColor = UIColor.red.withAlphaComponent(0.38)
                fillRing.strokeColor = .clear
                fillRing.setScale(0.12)
                warn.addChild(fillRing)
                let expand = SKAction.scale(to: 1.0, duration: 0.65)
                expand.timingMode = .easeIn
                fillRing.run(expand)

                warn.run(SKAction.sequence([
                    SKAction.wait(forDuration: 0.65),
                    SKAction.run { [weak self] in
                        guard let self, boss.hp > 0, !self.battleEnded else { return }
                        SoundManager.shared.play(.explosion)
                        self.triggerFeedback(.large, at: targetPt, color: .orange, allowHitStop: false)
                        let d = hypot(self.playerNode.position.x - targetPt.x, self.playerNode.position.y - targetPt.y)
                        if d <= 60 {
                            self.damagePlayer(amount: boss.contactDamage * 1.25)
                        }
                    },
                    SKAction.removeFromParent()
                ]))
            }
        }
    }

    private func showLaserTelegraph(from origin: CGPoint, angle: CGFloat, length: CGFloat, completion: @escaping () -> Void) {
        let path = CGMutablePath()
        path.move(to: origin)
        path.addLine(to: CGPoint(x: origin.x + cos(angle) * length, y: origin.y + sin(angle) * length))
        let line = SKShapeNode(path: path)
        line.strokeColor = UIColor.red.withAlphaComponent(0.55)
        line.lineWidth = 2.5
        telegraphLayer.addChild(line)
        let pulse = SKAction.sequence([
            SKAction.fadeAlpha(to: 1.0, duration: 0.14),
            SKAction.fadeAlpha(to: 0.45, duration: 0.14),
            SKAction.fadeAlpha(to: 1.0, duration: 0.14)
        ])
        line.run(SKAction.sequence([
            pulse,
            SKAction.run(completion),
            SKAction.removeFromParent()
        ]))
    }

    private func moveEnemy(_ e: EnemyEntity, dx: CGFloat, dy: CGFloat) {
        let cur = e.node.position
        var nextPos = CGPoint(
            x: max(arenaRect.minX + e.radius, min(arenaRect.maxX - e.radius, cur.x + dx)),
            y: max(arenaRect.minY + e.radius, min(arenaRect.maxY - e.radius, cur.y + dy))
        )

        // Obstacle-aware steering with wall slide (flying bats pass over water & stone; grounded mobs steer around)
        if e.archetype != .batSwarm && !e.isBoss {
            for obs in obstacles where obs.kind.blocksGroundMovement {
                let expanded = obs.rect.insetBy(dx: -e.radius, dy: -e.radius)
                if expanded.contains(nextPos) {
                    let tryX = CGPoint(x: nextPos.x, y: cur.y)
                    let tryY = CGPoint(x: cur.x, y: nextPos.y)
                    if !expanded.contains(tryX) {
                        nextPos = tryX
                    } else if !expanded.contains(tryY) {
                        nextPos = tryY
                    } else {
                        nextPos = cur
                    }
                }
            }
        }
        e.node.position = nextPos
    }

    private func spawnEnemyProjectile(from pos: CGPoint, angle: CGFloat, speed: CGFloat, damage: Double, color: UIColor) {
        let finalSpeed = speed * (fastBulletModifier ? 1.20 : 1.0)
        let tex = SpriteTextureFactory.shared.projectileTexture(style: "orb", color: color, size: CGSize(width: 16, height: 16))
        let node = SKSpriteNode(texture: tex, size: CGSize(width: 14, height: 14))
        node.position = pos
        node.zPosition = 24
        projectileLayer.addChild(node)

        let proj = ProjectileEntity(
            node: node, isPlayer: false, isSubWeapon: false,
            velocity: CGVector(dx: cos(angle) * finalSpeed, dy: sin(angle) * finalSpeed),
            speed: finalSpeed, damage: damage, isCrit: false, isLightwing: false,
            radius: 7, lifetime: 3.4, originPoint: pos,
            piercing: false, wallPiercing: false, wallBouncesLeft: 0, ricochetsLeft: 0,
            splitOnHit: false, homing: false, explosiveRadius: 0,
            isMultiHitRing: false, multiHitRemaining: 1, elements: []
        )
        projectiles.append(proj)
    }

    // MARK: - Projectile Simulation (Tracking Eye, Ricochet, Wall Bounce, Split, AoE)

    private func updateProjectiles(dt: Double) {
        for i in stride(from: projectiles.count - 1, through: 0, by: -1) {
            let p = projectiles[i]
            p.lifetime -= dt
            if p.lifetime <= 0 {
                p.node.removeFromParent()
                projectiles.remove(at: i)
                continue
            }

            // Tracking Eye smooth homing steer
            if p.isPlayer && p.homing {
                if let target = findNearestEnemy(from: p.node.position, excluding: p.hitEnemyIds, ignoreWalls: p.wallPiercing) {
                    let desiredAngle = atan2(target.node.position.y - p.node.position.y,
                                             target.node.position.x - p.node.position.x)
                    let curAngle = atan2(p.velocity.dy, p.velocity.dx)
                    var diff = desiredAngle - curAngle
                    while diff > .pi { diff -= .pi * 2 }
                    while diff < -.pi { diff += .pi * 2 }
                    let turn = max(-9.5 * CGFloat(dt), min(9.5 * CGFloat(dt), diff))
                    let nextA = curAngle + turn
                    p.velocity = CGVector(dx: cos(nextA) * p.speed, dy: sin(nextA) * p.speed)
                    p.node.zRotation = nextA - .pi / 2
                }
            }

            // Slow Field slows incoming enemy projectiles!
            var bulletSlow: CGFloat = 1.0
            if !p.isPlayer && modifiers.slowField {
                let dPlayer = hypot(p.node.position.x - playerNode.position.x, p.node.position.y - playerNode.position.y)
                if dPlayer < 142 { bulletSlow = 0.56 }
            }

            p.node.position.x += p.velocity.dx * bulletSlow * CGFloat(dt)
            p.node.position.y += p.velocity.dy * bulletSlow * CGFloat(dt)

            // Arena Wall Bounce / Removal
            var bounced = false
            if p.node.position.x <= arenaRect.minX + 6 || p.node.position.x >= arenaRect.maxX - 6 {
                if p.wallBouncesLeft > 0 {
                    p.wallBouncesLeft -= 1
                    p.velocity.dx = -p.velocity.dx
                    p.node.zRotation = atan2(p.velocity.dy, p.velocity.dx) - .pi / 2
                    bounced = true
                } else {
                    p.node.removeFromParent()
                    projectiles.remove(at: i)
                    continue
                }
            }
            if !bounced && (p.node.position.y <= arenaRect.minY + 6 || p.node.position.y >= arenaRect.maxY - 6) {
                if p.wallBouncesLeft > 0 {
                    p.wallBouncesLeft -= 1
                    p.velocity.dy = -p.velocity.dy
                    p.node.zRotation = atan2(p.velocity.dy, p.velocity.dx) - .pi / 2
                } else {
                    p.node.removeFromParent()
                    projectiles.remove(at: i)
                    continue
                }
            }

            // Obstacle Collision (only stone, brick walls, and barrels block bullets — water & spikes let bullets fly over!)
            if !p.wallPiercing {
                var hitWall = false
                var hitBarrel: ArenaObstacle?
                for obs in obstacles where obs.kind.blocksProjectiles && obs.rect.contains(p.node.position) {
                    if obs.kind == .barrel && p.isPlayer {
                        hitBarrel = obs
                        hitWall = true
                        break
                    }
                    if p.wallBouncesLeft > 0 {
                        p.wallBouncesLeft -= 1
                        // Reflect along the closer face axis for crisp wall-bounce feel
                        let dxEdge = min(abs(p.node.position.x - obs.rect.minX), abs(p.node.position.x - obs.rect.maxX))
                        let dyEdge = min(abs(p.node.position.y - obs.rect.minY), abs(p.node.position.y - obs.rect.maxY))
                        if dxEdge < dyEdge {
                            p.velocity.dx = -p.velocity.dx
                        } else {
                            p.velocity.dy = -p.velocity.dy
                        }
                        p.node.zRotation = atan2(p.velocity.dy, p.velocity.dx) - .pi / 2
                        spawnPooledBurst(at: p.node.position, count: 4, color: .white, speedRange: 45...95, baseSize: 6, duration: 0.16, directionAngle: nil, spread: .pi * 2)
                    } else {
                        hitWall = true
                        spawnPooledBurst(at: p.node.position, count: 3, color: UIColor(white: 0.85, alpha: 0.9), speedRange: 35...80, baseSize: 5, duration: 0.14, directionAngle: nil, spread: .pi * 2)
                    }
                    break
                }
                if let barrel = hitBarrel {
                    damageBarrel(barrel, amount: max(1, p.damage))
                }
                if hitWall {
                    p.node.removeFromParent()
                    projectiles.remove(at: i)
                    continue
                }
            }

            // Collision Detection
            if p.isPlayer {
                var consumeProjectile = false
                for enemy in enemies where enemy.hp > 0 {
                    if !p.isMultiHitRing && p.hitEnemyIds.contains(enemy.id) { continue }
                    let d = hypot(enemy.node.position.x - p.node.position.x, enemy.node.position.y - p.node.position.y)
                    if d <= enemy.radius + p.radius {
                        p.hitEnemyIds.insert(enemy.id)

                        // Combo stacking for Beam Staff / Oracle Spear
                        if !p.isSubWeapon {
                            comboCount += 1
                            comboDecayTimer = 2.6
                        }

                        var hitDMG = p.damage
                        if modifiers.bossSlayer && enemy.isBoss { hitDMG *= 1.25 }
                        if enemy.vulnerableTimer > 0 { hitDMG *= 1.35 }
                        if enemy.spriteAweTimer > 0 { hitDMG *= 1.15 }
                        if modifiers.longRangePower {
                            let travel = hypot(p.node.position.x - p.originPoint.x, p.node.position.y - p.originPoint.y)
                            hitDMG *= (1.0 + min(0.40, Double(travel / 320.0) * 0.40))
                        }

                        applyDamage(to: enemy, amount: hitDMG, isCrit: p.isCrit, element: p.elements.first ?? .none, hitDirection: p.velocity)
                        for extraElem in p.elements.dropFirst() {
                            applyElementEffect(to: enemy, element: extraElem)
                        }

                        // Dracoola vampiric crit heal
                        if p.isCrit && ([config.playerStats.activeHeroId] + config.playerStats.resonanceHeroIds).contains("hero_dracoola") {
                            healPlayer(amount: playerMaxHP * 0.025)
                        }

                        // Dragoon / Bomb AoE Explosion
                        if p.explosiveRadius > 0 {
                            triggerExplosion(at: enemy.node.position, radius: p.explosiveRadius, damage: hitDMG * 0.65)
                        }

                        // Split Shot (3 mini projectiles)
                        if p.splitOnHit {
                            p.splitOnHit = false
                            spawnSplitProjectiles(from: p, excluding: enemy.id)
                        }

                        // Etched Rune: Sword Strike Split
                        if p.splitMiniStrike {
                            p.splitMiniStrike = false
                            spawnFlyingSword(count: 2)
                        }

                        if p.isMultiHitRing {
                            p.multiHitRemaining -= 1
                            if p.multiHitRemaining <= 0 { consumeProjectile = true; break }
                        } else if p.ricochetsLeft > 0,
                                  let nextEnemy = findNearestEnemy(from: enemy.node.position, excluding: p.hitEnemyIds, ignoreWalls: true) {
                            p.ricochetsLeft -= 1
                            let a = atan2(nextEnemy.node.position.y - p.node.position.y,
                                          nextEnemy.node.position.x - p.node.position.x)
                            p.velocity = CGVector(dx: cos(a) * p.speed, dy: sin(a) * p.speed)
                            p.node.zRotation = a - .pi / 2
                        } else if !p.piercing {
                            consumeProjectile = true
                            break
                        }
                    }
                }
                if consumeProjectile {
                    p.node.removeFromParent()
                    projectiles.remove(at: i)
                }
            } else {
                // Enemy bullet hitting player
                let d = hypot(playerNode.position.x - p.node.position.x, playerNode.position.y - p.node.position.y)
                if d <= p.radius + 15 * CGFloat(modifiers.sizeScale) {
                    damagePlayer(amount: p.damage)
                    p.node.removeFromParent()
                    projectiles.remove(at: i)
                }
            }
        }
    }

    private func spawnSplitProjectiles(from parent: ProjectileEntity, excluding enemyId: UUID) {
        let baseA = atan2(parent.velocity.dy, parent.velocity.dx)
        for spread in [-0.55, 0.0, 0.55] {
            let a = baseA + CGFloat(spread)
            let tex = SpriteTextureFactory.shared.projectileTexture(style: "arrow", color: .cyan, size: CGSize(width: 9, height: 18))
            let node = SKSpriteNode(texture: tex, size: CGSize(width: 9, height: 18))
            node.position = parent.node.position
            node.zRotation = a - .pi / 2
            node.zPosition = 25
            projectileLayer.addChild(node)

            let child = ProjectileEntity(
                node: node, isPlayer: true, isSubWeapon: true,
                velocity: CGVector(dx: cos(a) * 480, dy: sin(a) * 480),
                speed: 480, damage: parent.damage * 0.35, isCrit: false, isLightwing: false,
                radius: 7, lifetime: 0.75, originPoint: parent.node.position,
                piercing: false, wallPiercing: parent.wallPiercing, wallBouncesLeft: 0, ricochetsLeft: 0,
                splitOnHit: false, homing: parent.homing, explosiveRadius: parent.explosiveRadius * 0.5,
                isMultiHitRing: false, multiHitRemaining: 1, elements: parent.elements
            )
            child.hitEnemyIds.insert(enemyId)
            projectiles.append(child)
        }
    }

    private func triggerExplosion(at pos: CGPoint, radius: CGFloat, damage: Double) {
        SoundManager.shared.play(.explosion)
        let boom = SKShapeNode(circleOfRadius: radius * 0.35)
        boom.position = pos
        boom.fillColor = UIColor.orange.withAlphaComponent(0.45)
        boom.strokeColor = UIColor.yellow
        boom.lineWidth = 2.5
        boom.zPosition = 30
        fxLayer.addChild(boom)
        boom.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 2.8, duration: 0.2), SKAction.fadeOut(withDuration: 0.2)]),
            SKAction.removeFromParent()
        ]))

        for enemy in enemies where enemy.hp > 0 {
            if hypot(enemy.node.position.x - pos.x, enemy.node.position.y - pos.y) <= radius + enemy.radius {
                applyRawDamage(to: enemy, amount: damage, color: .orange, isCrit: false)
            }
        }
    }

    // MARK: - Damage, Elements, Death & Drops

    private func applyDamage(to enemy: EnemyEntity, amount: Double, isCrit: Bool, element: ElementType, hitDirection: CGVector = .zero) {
        let color: UIColor = isCrit ? UIColor(red: 1.0, green: 0.86, blue: 0.14, alpha: 1) : (element == .none ? .white : UIColor(element.color))
        applyRawDamage(to: enemy, amount: amount, color: color, isCrit: isCrit, hitDirection: hitDirection)
        if element != .none && enemy.hp > 0 {
            applyElementEffect(to: enemy, element: element)
        }
    }

    private func applyElementEffect(to enemy: EnemyEntity, element: ElementType) {
        let elemRuneBonus = config.playerStats.activeRuneIds.contains("rn_enh_element_seal") ? 1.22 : 1.0
        switch element {
        case .fire:
            let cleoMult = ([config.playerStats.activeHeroId] + config.playerStats.resonanceHeroIds).contains("hero_cleo") ? 1.6 : 1.0
            let superMult = modifiers.superBlaze ? 2.5 : 1.0
            enemy.burnTimer = 3.0
            enemy.burnDPS = config.playerStats.baseATK * 0.22 * superMult * cleoMult * elemRuneBonus
        case .ice:
            if enemy.freezeImmunityTimer <= 0 {
                enemy.freezeTimer = modifiers.superFreeze ? 2.1 : 1.4
                enemy.freezeImmunityTimer = 7.0
                enemy.superFreezePending = modifiers.superFreeze
                let instantDMG = config.playerStats.baseATK * (modifiers.superFreeze ? 2.4 : 0.85) * elemRuneBonus
                applyRawDamage(to: enemy, amount: instantDMG, color: .cyan, isCrit: false)
            }
        case .lightning:
            let maxJumps = modifiers.superBolt ? 7 : 4
            let jumpRadius: CGFloat = modifiers.superBolt ? 185 : 125
            let boltDMG = config.playerStats.baseATK * (modifiers.superBolt ? 0.55 : 0.35) * elemRuneBonus
            var jumped = 0
            for other in enemies where other.hp > 0 && other.id != enemy.id {
                if hypot(other.node.position.x - enemy.node.position.x, other.node.position.y - enemy.node.position.y) <= jumpRadius {
                    drawLaserFlash(from: enemy.node.position, to: other.node.position, color: UIColor(ElementType.lightning.color))
                    applyRawDamage(to: other, amount: boltDMG, color: UIColor(ElementType.lightning.color), isCrit: false)
                    jumped += 1
                    if jumped >= maxJumps { break }
                }
            }
        case .poison:
            enemy.poisonActive = true
            let superMult = modifiers.superVenom ? 3.0 : 1.0
            enemy.poisonDPS = config.playerStats.baseATK * 0.42 * superMult * elemRuneBonus
        case .none:
            break
        }
    }

    private func applyRawDamage(to enemy: EnemyEntity, amount: Double, color: UIColor, isCrit: Bool, hitDirection: CGVector = .zero) {
        guard enemy.hp > 0 else { return }
        let finalDMG = max(1, amount)
        enemy.hp -= finalDMG
        totalDamageDealt += finalDMG

        // Hit flash (respects reduceFlashing accessibility toggle)
        if runtimeReduceFlashing {
            enemy.node.color = UIColor(red: 1.0, green: 0.65, blue: 0.35, alpha: 1.0)
            enemy.node.colorBlendFactor = 0.32
        } else {
            enemy.node.color = .white
            enemy.node.colorBlendFactor = isCrit ? 0.82 : 0.68
        }
        enemy.hitFlashTimer = 0.075
        SoundManager.shared.play(isCrit ? .critHit : .hitEnemy)

        // Eased squash-and-stretch impact pop (visual only; collision radius untouched)
        popNodeScale(enemy.node, sx: isCrit ? 1.24 : 1.14, sy: isCrit ? 0.80 : 0.88, duration: 0.13)

        // Directional knockback impulse on non-boss enemies
        if !enemy.isBoss && enemy.archetype != .turretPlant {
            let dirLen = hypot(hitDirection.dx, hitDirection.dy)
            if dirLen > 0.1 {
                let impulse: CGFloat = isCrit ? 170 : 105
                enemy.knockbackVelocity = CGVector(
                    dx: (hitDirection.dx / dirLen) * impulse,
                    dy: (hitDirection.dy / dirLen) * impulse
                )
            }
        }

        // Tiered feedback bundle: crits get punchier sparks + brief trauma + crisp micro hit-stop
        if isCrit {
            triggerFeedback(.medium, at: enemy.node.position, direction: hitDirection, color: color, allowHitStop: true)
            SoundManager.shared.haptic(.light)
        } else {
            let dirAngle = hypot(hitDirection.dx, hitDirection.dy) > 0.1 ? atan2(hitDirection.dy, hitDirection.dx) : nil
            spawnPooledBurst(at: enemy.node.position, count: 3, color: color, speedRange: 36...92, baseSize: 6.5, duration: 0.18, directionAngle: dirAngle, spread: 1.1)
        }

        if config.damageNumbersEnabled {
            spawnDamageText(value: Int(finalDMG), at: enemy.node.position, color: color, isCrit: isCrit)
        }

        // Update mini HP bar
        let ratio = max(0, min(1, enemy.hp / enemy.maxHP))
        enemy.hpBarFill.xScale = CGFloat(ratio)

        // Seal Battle: boss never dies, keeps absorbing damage for 120s DPS score!
        if config.mode == .sealBattle && enemy.isBoss && enemy.hp <= 1 {
            enemy.hp = enemy.maxHP
            enemy.hpBarFill.xScale = 1.0
            triggerFeedback(.large, at: enemy.node.position, color: .yellow, allowHitStop: true)
            showBanner("Boss 护盾重置！继续极限输出！")
            return
        }

        if enemy.hp <= 0 {
            handleEnemyDeath(enemy)
        }
    }

    private func handleEnemyDeath(_ enemy: EnemyEntity) {
        killsCount += 1
        let pos = enemy.node.position

        // Tiered death feedback (pooled sprite particles, trauma, hit-stop & zoom punch on Boss kill)
        if enemy.isBoss {
            triggerFeedback(.large, at: pos, color: .yellow, allowHitStop: true)
            SoundManager.shared.haptic(.heavy)
            SoundManager.shared.play(.explosion)
        } else {
            triggerFeedback(.medium, at: pos, color: .orange, allowHitStop: false)
        }

        // Bomber Imp explodes on death!
        if enemy.archetype == .bomberImp {
            let d = hypot(playerNode.position.x - pos.x, playerNode.position.y - pos.y)
            if d < 72 { damagePlayer(amount: enemy.contactDamage * 1.3) }
        }

        // Kill-trigger skills
        if modifiers.demonSlayerEnabled {
            demonSlayerStacks = min(5, demonSlayerStacks + 1)
            demonSlayerTimer = 3.0
        }
        if modifiers.pursuitStrike {
            spawnFlyingSword(count: modifiers.twinStrike ? 2 : 1)
        }
        if modifiers.demonslayerMeteor && Double.random(in: 0...1) < 0.38 {
            spawnMeteor(at: pos)
        }
        if modifiers.demonRecovery && Double.random(in: 0...1) < 0.20 {
            healPlayer(amount: playerMaxHP * 0.05)
        }

        // Drops
        if config.mode != .pvpArena {
            spawnDrop(kind: "exp", value: enemy.isBoss ? 85 : 22, at: pos)
            spawnDrop(kind: "gold", value: enemy.isBoss ? 320 : (config.mode == .goldCave ? 180 : 35), at: CGPoint(x: pos.x + 12, y: pos.y))
            if !noHeartsModifier && Double.random(in: 0...1) < (enemy.isBoss ? 1.0 : 0.14) {
                spawnDrop(kind: "heart", value: 0.25, at: CGPoint(x: pos.x - 12, y: pos.y))
            }
        }

        enemy.node.removeFromParent()
        enemies.removeAll { $0.id == enemy.id }

        // Boss kill triggers Devil if no damage taken (or Underworld Warrior / Devil Pact)
        if enemy.isBoss && !enemy.isPvPOpponent && config.mode == .campaign {
            if !tookDamageThisBoss || modifiers.underworldWarrior {
                queueSkillOffer(.devil)
            } else {
                queueSkillOffer(.luckyWheel)
            }
            if config.chapter.format == .timedSurvival && finalBossSpawned {
                finishBattle(victory: true)
            }
        }

        // PvP Arena Duel Victory!
        if enemy.isPvPOpponent {
            finishBattle(victory: true)
        }
    }

    private func damagePlayer(amount: Double) {
        guard invincibilityTimer <= 0, !battleEnded else { return }

        // Dodge check
        if Double.random(in: 0...1) < min(0.65, modifiers.dodgeRateBonus) {
            spawnDamageText(value: 0, customText: "闪避!", at: playerNode.position, color: .cyan, isCrit: false)
            invincibilityTimer = 0.35
            return
        }

        // Shield check (Sacred Protection / Guardian Rune / Legendary Armor)
        if shieldStacks > 0 {
            shieldStacks -= 1
            invincibilityTimer = 0.85
            SoundManager.shared.play(.heal)
            spawnDamageText(value: 0, customText: "护盾抵挡", at: playerNode.position, color: .cyan, isCrit: false)
            return
        }

        let reduced = max(1, amount * (1.0 - config.playerStats.baseDamageReduction))
        playerHP -= reduced
        tookDamageThisBoss = true
        invincibilityTimer = modifiers.angelicShelter ? 2.0 : 0.65
        SoundManager.shared.play(.playerHurt)
        SoundManager.shared.haptic(.heavy)
        triggerFeedback(.large, at: playerNode.position, color: .red, allowHitStop: true)
        popNodeScale(playerNode, sx: 1.25, sy: 0.78, duration: 0.16, baseScale: CGFloat(modifiers.sizeScale))
        emitDamageScreenFlash()

        if config.damageNumbersEnabled {
            spawnDamageText(value: -Int(reduced), customText: "-\(Int(reduced))", at: playerNode.position, color: .red, isCrit: false)
        }

        if modifiers.woundedWarriorEnabled { woundedWarriorTimer = 5.0 }
        if modifiers.riposteStrike { spawnFlyingSword(count: 5) }

        // Legendary Echo/Oracle Armor: damage triggers brief shield!
        if config.playerStats.armorRarity >= .legendary && armorShieldCooldown <= 0 {
            armorShieldCooldown = 14.0
            shieldStacks = min(4, shieldStacks + 1)
        }

        if playerHP <= 0 {
            if modifiers.reviveCharges > 0 {
                modifiers.reviveCharges -= 1
                playerHP = playerMaxHP
                invincibilityTimer = 2.5
                clearEnemyProjectiles()
                SoundManager.shared.play(.levelUp)
                showBanner("不死复活！生命值已回满！")
            } else {
                playerHP = 0
                finishBattle(victory: false)
            }
        }
    }

    private func healPlayer(amount: Double) {
        let actual = amount * modifiers.heartRecoveryMultiplier
        playerHP = min(playerMaxHP, playerHP + actual)
        SoundManager.shared.play(.heal)
        spawnDamageText(value: Int(actual), customText: "+\(Int(actual))", at: playerNode.position, color: .green, isCrit: false)
    }

    private func clearEnemyProjectiles() {
        for i in stride(from: projectiles.count - 1, through: 0, by: -1) where !projectiles[i].isPlayer {
            projectiles[i].node.removeFromParent()
            projectiles.remove(at: i)
        }
    }

    // MARK: - Drops & EXP Magnet

    private func spawnDrop(kind: String, value: Double, at pos: CGPoint) {
        let tex = SpriteTextureFactory.shared.dropTexture(kind: kind)
        let node = SKSpriteNode(texture: tex, size: CGSize(width: 20, height: 20))
        node.position = pos
        node.zPosition = 16
        node.setScale(0.35)
        entityLayer.addChild(node)

        // Pop-out bounce arc so drops feel tactile and read distinctly from projectiles (game-visuals)
        let scatterX = CGFloat.random(in: -14...14)
        let scatterY = CGFloat.random(in: -10...14)
        let targetPos = CGPoint(
            x: max(arenaRect.minX + 20, min(arenaRect.maxX - 20, pos.x + scatterX)),
            y: max(arenaRect.minY + 20, min(arenaRect.maxY - 20, pos.y + scatterY))
        )
        let popUp = SKAction.group([
            SKAction.move(to: CGPoint(x: (pos.x + targetPos.x) * 0.5, y: max(pos.y, targetPos.y) + 14), duration: 0.12),
            SKAction.scale(to: 1.15, duration: 0.12)
        ])
        popUp.timingMode = .easeOut
        let land = SKAction.group([
            SKAction.move(to: targetPos, duration: 0.12),
            SKAction.scale(to: 1.0, duration: 0.12)
        ])
        land.timingMode = .easeIn
        let bob = SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.08, duration: 0.55),
            SKAction.scale(to: 0.96, duration: 0.55)
        ]))
        node.run(SKAction.sequence([popUp, land, bob]))

        drops.append(DropEntity(node: node, kind: kind, value: value, magnetized: false))
    }

    private func updateDrops(dt: Double) {
        for i in stride(from: drops.count - 1, through: 0, by: -1) {
            let d = hypot(playerNode.position.x - drops[i].node.position.x,
                          playerNode.position.y - drops[i].node.position.y)
            let isPickupableNow = drops[i].kind == "exp" || drops[i].kind == "gold" ||
                (drops[i].kind == "heart" && playerHP < playerMaxHP) ||
                drops[i].kind.hasPrefix("potion_")

            if isPickupableNow && (drops[i].magnetized || d < 88) {
                drops[i].magnetized = true
                let dx = playerNode.position.x - drops[i].node.position.x
                let dy = playerNode.position.y - drops[i].node.position.y
                let dist = max(1, d)
                drops[i].node.position.x += (dx / dist) * 440 * CGFloat(dt)
                drops[i].node.position.y += (dy / dist) * 440 * CGFloat(dt)
            }

            if d < 24 && isPickupableNow {
                let item = drops[i]
                item.node.removeFromParent()
                drops.remove(at: i)
                switch item.kind {
                case "exp":
                    gainRunExp(item.value)
                    triggerFeedback(.small, at: playerNode.position, color: .cyan, allowHitStop: false)
                case "gold":
                    goldCollected += Int(item.value)
                    SoundManager.shared.play(.coin)
                    triggerFeedback(.small, at: playerNode.position, color: .yellow, allowHitStop: false)
                case "heart":
                    healPlayer(amount: playerMaxHP * item.value)
                    triggerFeedback(.small, at: playerNode.position, color: .green, allowHitStop: false)
                case "potion_invincible":
                    invincibilityTimer = max(invincibilityTimer, 2.5)
                    showBanner("无敌魔药生效 (2.5s)")
                    SoundManager.shared.play(.levelUp)
                    triggerFeedback(.medium, at: playerNode.position, color: .yellow, allowHitStop: false)
                case "potion_frenzy":
                    frenzyTimer = 5.0
                    showBanner("狂暴魔药生效！攻速暴击大涨")
                    SoundManager.shared.play(.levelUp)
                    triggerFeedback(.medium, at: playerNode.position, color: .magenta, allowHitStop: false)
                default:
                    break
                }
            }
        }
    }

    private func gainRunExp(_ amount: Double) {
        currentExp += amount
        while currentExp >= expToNext {
            currentExp -= expToNext
            runLevel += 1
            expToNext = 90 + Double(runLevel - 1) * 45
            SoundManager.shared.play(.levelUp)
            queueSkillOffer(.levelUp)
        }
    }

    // MARK: - Wave Orchestration & Room Transitions

    private func checkWaveProgression(dt: Double) {
        guard enemies.isEmpty, !battleEnded else { return }
        if config.mode == .pvpArena || config.mode == .sealBattle { return }
        if config.mode == .campaign && config.chapter.format == .timedSurvival { return }

        // Magnetize EXP & Gold drops on wave clear
        for i in 0..<drops.count where drops[i].kind == "exp" || drops[i].kind == "gold" {
            drops[i].magnetized = true
        }

        let usesDoorPortal = (config.mode == .campaign && config.chapter.format == .classic50) || config.mode == .skyTower

        if currentWave >= totalWaves {
            finishBattle(victory: true)
            return
        }

        if usesDoorPortal {
            if !waveClearedWaitingPortal {
                waveClearedWaitingPortal = true
                portalNode?.alpha = 1.0
                if let ring = portalPulseRing {
                    ring.removeAllActions()
                    ring.setScale(0.95)
                    ring.alpha = 0.85
                    let pulse = SKAction.sequence([
                        SKAction.group([SKAction.scale(to: 1.24, duration: 0.75), SKAction.fadeAlpha(to: 0.15, duration: 0.75)]),
                        SKAction.group([SKAction.scale(to: 0.95, duration: 0.01), SKAction.fadeAlpha(to: 0.85, duration: 0.01)])
                    ])
                    ring.run(SKAction.repeatForever(pulse))
                }
                DispatchQueue.main.async { self.hud.portalReady = true }
                triggerPostWaveOffers(completedWave: currentWave)
            }
            if let portal = portalNode {
                let d = hypot(playerNode.position.x - portal.position.x, playerNode.position.y - portal.position.y)
                if d < 52 {
                    waveClearedWaitingPortal = false
                    portalNode?.alpha = 0.25
                    portalPulseRing?.removeAllActions()
                    portalPulseRing?.alpha = 0
                    DispatchQueue.main.async { self.hud.portalReady = false }
                    currentWave += 1
                    playerNode.position = CGPoint(x: arenaRect.midX, y: arenaRect.minY + 76)
                    // Hard-reset camera pan on room teleport to avoid slingshot whip (camera-systems)
                    cameraPanOffset = .zero
                    clearDropsForRoomChange()
                    spawnWave(currentWave)
                }
            }
        } else {
            // Defense50 & GoldCave: single arena! Keep hearts/potions on ground and auto-advance wave!
            if !waveClearedWaitingPortal {
                waveClearedWaitingPortal = true
                waveTransitionTimer = 1.35
                triggerPostWaveOffers(completedWave: currentWave)
            } else {
                waveTransitionTimer -= dt
                if waveTransitionTimer <= 0 {
                    waveClearedWaitingPortal = false
                    currentWave += 1
                    spawnWave(currentWave)
                }
            }
        }
    }

    private func triggerPostWaveOffers(completedWave: Int) {
        if config.mode == .skyTower {
            queueSkillOffer(.valkyrie)
        } else if config.mode == .goldCave {
            if completedWave % 3 == 0 {
                queueSkillOffer(.luckyWheel)
            }
        } else if config.mode == .campaign {
            if completedWave % 10 == 5 {
                queueSkillOffer(.valkyrie)
            } else if completedWave % 10 == 9 {
                queueSkillOffer(.angel)
            }
        }
    }

    private func clearDropsForRoomChange() {
        for d in drops { d.node.removeFromParent() }
        drops.removeAll()
        clearEnemyProjectiles()
    }

    private func spawnWave(_ wave: Int) {
        clearEnemyProjectiles()
        rebuildObstacles(forWave: wave)

        // Wave-start bonuses
        if modifiers.sacredProtection {
            shieldStacks = min(4, shieldStacks + 1)
        }
        if modifiers.blitzStrike {
            spawnFlyingSword(count: modifiers.twinStrike ? 10 : 5)
        }

        if config.mode == .sealBattle {
            spawnBoss(archetype: config.chapter.bossArchetype, scaleFactor: 8.5)
            showBanner("封印之战开始！120 秒极限输出！")
            return
        }

        let isBossWave = (config.mode == .campaign && wave % 10 == 0) ||
            (config.mode == .skyTower && wave == 5) ||
            (config.mode == .goldCave && wave == 10)

        if isBossWave {
            tookDamageThisBoss = false
            if modifiers.bossSlayer {
                playerHP = playerMaxHP
            }
            SoundManager.shared.play(.bossAlert)
            let bosses: [EnemyArchetype] = [
                .bossTroll, .bossNecromancer, .bossInferno, .bossFrostWyrm,
                .bossVoidAngel, .bossHydra, .bossStormTitan, .bossCrimsonLord
            ]
            let bossType = wave == totalWaves ? config.chapter.bossArchetype : bosses[(wave / 10 + config.chapter.id) % bosses.count]
            spawnBoss(archetype: bossType, scaleFactor: 1.0 + Double(wave) * 0.04)
            showBanner("⚠️ 第 \(wave) 波 · \(bossDisplayName(bossType)) 降临！")
            return
        }

        let mobCount = min(11, 3 + wave / 2 + (config.mode == .goldCave ? 2 : 0))
        for _ in 0..<mobCount {
            spawnSingleMob(difficultyWave: wave)
        }
    }

    private func startPvPArenaDuel() {
        // Grant player 3 random Arena skills automatically like real Archero 2!
        let drafted = drawWeightedSkills(provider: .valkyrie, count: 3)
        for sk in drafted { applySkill(sk) }
        showBanner("竞技场自动对战 · 3 项随机技能已装配！")

        // Spawn AI Rival Hero
        let oppHP = playerMaxHP * Double.random(in: 0.92...1.12)
        let oppDMG = config.playerStats.baseATK * Double.random(in: 0.34...0.45)
        let tex = SpriteTextureFactory.shared.enemyTexture(archetype: .bossVoidAngel)
        let node = SKSpriteNode(texture: tex, size: CGSize(width: 60, height: 60))
        node.position = CGPoint(x: arenaRect.midX, y: arenaRect.maxY - 100)
        node.zPosition = 20
        entityLayer.addChild(node)

        let (bg, fill) = attachMiniHPBar(to: node, width: 52, yOffset: 36, color: .systemPink)
        let rival = EnemyEntity(
            archetype: .bossVoidAngel, isBoss: true, isPvPOpponent: true,
            node: node, hpBarBg: bg, hpBarFill: fill,
            hp: oppHP, contactDamage: oppDMG, moveSpeed: 135, radius: 26, aiTimer: 0.7
        )
        enemies.append(rival)
        DispatchQueue.main.async {
            self.hud.opponentHeroName = "天梯对手 · 暗影游侠"
            self.hud.opponentMaxHP = oppHP
            self.hud.opponentHP = oppHP
        }
    }

    private func rebuildObstacles(forWave wave: Int) {
        if config.mode == .sealBattle {
            clearObstacles()
            DispatchQueue.main.async { self.hud.terrainLayoutName = "封印祭坛" }
            return
        }
        // Single-room defense keeps its randomized layout across waves within the same run (refreshes every 10 waves for variety!)
        if config.chapter.format == .defense50 && wave > 1 && wave % 10 != 1 { return }

        clearObstacles()

        let isBossWave = (config.mode == .campaign && wave % 10 == 0) ||
            (config.mode == .skyTower && wave == 5) ||
            (config.mode == .goldCave && wave == 10)

        let layout = ArenaTerrainGenerator.generate(
            arenaRect: arenaRect,
            chapterId: config.chapter.id,
            wave: wave,
            runSeed: runTerrainSeed,
            isBossWave: isBossWave,
            isPvP: config.mode == .pvpArena
        )
        reachableSpawnPoints = layout.reachableSpawnPoints

        let barrelHP = max(45, config.playerStats.baseATK * 1.9)
        var presentKinds: Set<ObstacleKind> = []

        for p in layout.placements {
            presentKinds.insert(p.kind)
            let tex: SKTexture
            let nodeSize: CGSize
            let zPos: CGFloat
            switch p.kind {
            case .stone:
                tex = SpriteTextureFactory.shared.stoneObstacleTexture(size: p.rect.size, themeHex: config.chapter.themeColorHex)
                nodeSize = CGSize(width: p.rect.width + 10, height: p.rect.height + 12)
                zPos = 13
            case .wall:
                tex = SpriteTextureFactory.shared.brickWallTexture(size: p.rect.size, themeHex: config.chapter.themeColorHex)
                nodeSize = CGSize(width: p.rect.width + 8, height: p.rect.height + 12)
                zPos = 14
            case .water:
                tex = SpriteTextureFactory.shared.waterPoolTexture(size: p.rect.size, flavor: layout.waterFlavor)
                nodeSize = p.rect.size
                zPos = 6
            case .spikes:
                tex = SpriteTextureFactory.shared.spikeTrapTexture(size: p.rect.size, active: false)
                nodeSize = p.rect.size
                zPos = 7
            case .barrel:
                tex = SpriteTextureFactory.shared.explosiveBarrelTexture(size: p.rect.size, damaged: false)
                nodeSize = CGSize(width: p.rect.width + 8, height: p.rect.height + 10)
                zPos = 13
            }

            let node = SKSpriteNode(texture: tex, size: nodeSize)
            node.position = CGPoint(x: p.rect.midX, y: p.rect.midY - (p.kind == .water || p.kind == .spikes ? 0 : 2))
            node.zPosition = zPos
            floorLayer.addChild(node)

            if p.kind == .water {
                let shimmer = SKAction.sequence([
                    SKAction.fadeAlpha(to: 0.86, duration: 1.1),
                    SKAction.fadeAlpha(to: 1.0, duration: 1.1)
                ])
                node.run(SKAction.repeatForever(shimmer))
            }

            let obs = ArenaObstacle(kind: p.kind, rect: p.rect, node: node, maxHP: barrelHP)
            if p.kind == .spikes {
                obs.cycleTimer = Double.random(in: 0.4...1.5)
            }
            obstacles.append(obs)
        }

        // Compose concise HUD terrain tag (e.g. "护城河桥 · 水域/巨石/爆裂桶")
        let orderedKinds: [ObstacleKind] = [.water, .wall, .stone, .barrel, .spikes]
        let tags = orderedKinds.filter { presentKinds.contains($0) }.prefix(3).map {
            $0 == .water ? layout.waterFlavor.label : $0.displayName
        }
        let summary = tags.isEmpty ? layout.archetypeName : "\(layout.archetypeName) · \(tags.joined(separator: "/"))"
        DispatchQueue.main.async {
            self.hud.terrainLayoutName = summary
        }
    }

    private func clearObstacles() {
        for obs in obstacles { obs.node.removeFromParent() }
        obstacles.removeAll()
        reachableSpawnPoints.removeAll()
    }

    private func updateObstacles(dt: Double) {
        let chapterScale = pow(1.36, Double(config.chapter.id - 1))
        let spikePlayerDamage = (28 + Double(currentWave) * 3.0) * chapterScale

        for obs in obstacles where obs.kind == .spikes {
            if obs.damageTickCooldown > 0 {
                obs.damageTickCooldown = max(0, obs.damageTickCooldown - dt)
            }
            obs.cycleTimer -= dt
            if obs.cycleTimer <= 0 {
                obs.spikesActive.toggle()
                obs.cycleTimer = obs.spikesActive ? 1.55 : 2.05
                obs.node.texture = SpriteTextureFactory.shared.spikeTrapTexture(size: obs.rect.size, active: obs.spikesActive)
                if obs.spikesActive {
                    popNodeScale(obs.node, sx: 1.07, sy: 1.07, duration: 0.14, baseScale: 1.0)
                }
            }

            if obs.spikesActive && obs.damageTickCooldown <= 0 {
                let hitRect = obs.rect.insetBy(dx: 3, dy: 3)
                if hitRect.contains(playerNode.position) {
                    obs.damageTickCooldown = 0.65
                    damagePlayer(amount: spikePlayerDamage)
                } else {
                    for e in enemies where e.hp > 0 && e.archetype != .batSwarm && !e.isBoss {
                        if hitRect.contains(e.node.position) {
                            obs.damageTickCooldown = 0.55
                            applyDamage(to: e, amount: config.playerStats.baseATK * 0.75, isCrit: false, element: .none)
                            break
                        }
                    }
                }
            }
        }
    }

    private func damageBarrel(_ barrel: ArenaObstacle, amount: Double) {
        guard barrel.hp > 0 else { return }
        barrel.hp -= amount
        popNodeScale(barrel.node, sx: 1.14, sy: 0.90, duration: 0.12, baseScale: 1.0)
        spawnPooledBurst(at: barrel.node.position, count: 5, color: .orange, speedRange: 50...115, baseSize: 7, duration: 0.18, directionAngle: nil, spread: .pi * 2)

        if barrel.hp <= 0 {
            detonateBarrel(barrel)
        } else if barrel.hp < barrel.maxHP * 0.65 {
            barrel.node.texture = SpriteTextureFactory.shared.explosiveBarrelTexture(size: barrel.rect.size, damaged: true)
        }
    }

    private func detonateBarrel(_ barrel: ArenaObstacle) {
        let center = CGPoint(x: barrel.rect.midX, y: barrel.rect.midY)
        barrel.node.removeFromParent()
        obstacles.removeAll { $0.id == barrel.id }

        SoundManager.shared.play(.explosion)
        triggerFeedback(.large, at: center, color: UIColor(red: 1.0, green: 0.52, blue: 0.14, alpha: 1), allowHitStop: true)

        // Expanding fiery shockwave ring
        let blastRadius: CGFloat = 92
        let ring = SKShapeNode(circleOfRadius: blastRadius)
        ring.position = center
        ring.strokeColor = UIColor(red: 1.0, green: 0.72, blue: 0.18, alpha: 0.95)
        ring.fillColor = UIColor(red: 1.0, green: 0.36, blue: 0.12, alpha: 0.28)
        ring.lineWidth = 3.5
        ring.setScale(0.18)
        ring.zPosition = 26
        fxLayer.addChild(ring)
        ring.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.05, duration: 0.22),
                SKAction.fadeOut(withDuration: 0.26)
            ]),
            SKAction.removeFromParent()
        ]))

        // AoE damage + burn to nearby enemies
        let blastDMG = max(90, config.playerStats.baseATK * 3.8 * (1.0 + modifiers.attackPowerBonus))
        for e in enemies where e.hp > 0 {
            let d = hypot(e.node.position.x - center.x, e.node.position.y - center.y)
            if d <= blastRadius + e.radius {
                let dir = CGVector(dx: e.node.position.x - center.x, dy: e.node.position.y - center.y)
                applyDamage(to: e, amount: blastDMG, isCrit: true, element: .fire, hitDirection: dir)
            }
        }

        // Chain reaction to adjacent barrels!
        let nearbyBarrels = obstacles.filter {
            $0.kind == .barrel && hypot($0.rect.midX - center.x, $0.rect.midY - center.y) <= blastRadius + 24
        }
        for other in nearbyBarrels {
            other.hp = 0
            detonateBarrel(other)
        }
    }

    private func spawnSingleMob(difficultyWave: Int) {
        let pool: [EnemyArchetype] = [.slimeRusher, .skeletonArcher, .batSwarm, .fireMage, .stoneGolem, .turretPlant, .bomberImp]
        let arch = pool.randomElement()!
        let chapterScale = pow(1.36, Double(config.chapter.id - 1)) * (config.mode == .skyTower ? (1.0 + Double(config.towerFloor) * 0.14) : 1.0)
        let waveScale = 1.0 + Double(difficultyWave - 1) * 0.12

        let baseHP: Double
        let speed: CGFloat
        switch arch {
        case .stoneGolem: baseHP = 390; speed = 52
        case .turretPlant: baseHP = 270; speed = 0
        case .batSwarm: baseHP = 155; speed = 115
        case .bomberImp: baseHP = 190; speed = 96
        default: baseHP = 230; speed = 74
        }

        let hp = baseHP * chapterScale * waveScale
        let dmg = (42 + Double(difficultyWave) * 4.5) * chapterScale

        // Safe-start spawn rule: pick from BFS-validated reachable points (>= 125pt from player), fallback to random clear spot
        let minSafeDist: CGFloat = 125
        var pos = CGPoint(x: arenaRect.midX, y: arenaRect.maxY - 64)
        let safeReachable = reachableSpawnPoints.filter {
            hypot($0.x - playerNode.position.x, $0.y - playerNode.position.y) >= minSafeDist
        }
        if let picked = safeReachable.randomElement() {
            pos = CGPoint(
                x: picked.x + CGFloat.random(in: -6...6),
                y: picked.y + CGFloat.random(in: -6...6)
            )
        } else {
            for _ in 0..<16 {
                let candidate = CGPoint(
                    x: CGFloat.random(in: (arenaRect.minX + 36)...(arenaRect.maxX - 36)),
                    y: CGFloat.random(in: (arenaRect.midY - 10)...(arenaRect.maxY - 46))
                )
                let distPlayer = hypot(candidate.x - playerNode.position.x, candidate.y - playerNode.position.y)
                let insideObstacle = obstacles.contains {
                    $0.kind.blocksGroundMovement && $0.rect.insetBy(dx: -24, dy: -24).contains(candidate)
                }
                if distPlayer >= minSafeDist && !insideObstacle {
                    pos = candidate
                    break
                }
            }
        }
        let tex = SpriteTextureFactory.shared.enemyTexture(archetype: arch)
        let node = SKSpriteNode(texture: tex, size: CGSize(width: 40, height: 40))
        node.position = pos
        node.zPosition = 18
        node.setScale(0.3)
        entityLayer.addChild(node)
        let appear = SKAction.scale(to: 1.0, duration: 0.16)
        appear.timingMode = .easeOut
        node.run(appear)

        let (bg, fill) = attachMiniHPBar(to: node, width: 34, yOffset: 24, color: .red)
        let entity = EnemyEntity(
            archetype: arch, isBoss: false, node: node, hpBarBg: bg, hpBarFill: fill,
            hp: hp, contactDamage: dmg, moveSpeed: speed, radius: 18, aiTimer: Double.random(in: 0.7...1.8)
        )
        enemies.append(entity)
    }

    private func spawnBoss(archetype: EnemyArchetype, scaleFactor: Double) {
        let chapterScale = pow(1.38, Double(config.chapter.id - 1)) * (config.mode == .skyTower ? (1.0 + Double(config.towerFloor) * 0.15) : 1.0)
        let hp = 2600 * chapterScale * scaleFactor
        let dmg = 78 * chapterScale

        let tex = SpriteTextureFactory.shared.enemyTexture(archetype: archetype)
        let node = SKSpriteNode(texture: tex, size: CGSize(width: 82, height: 82))
        node.position = CGPoint(x: arenaRect.midX, y: arenaRect.maxY - 108)
        node.zPosition = 19
        entityLayer.addChild(node)

        let (bg, fill) = attachMiniHPBar(to: node, width: 68, yOffset: 46, color: .orange)
        let boss = EnemyEntity(
            archetype: archetype, isBoss: true, node: node, hpBarBg: bg, hpBarFill: fill,
            hp: hp, contactDamage: dmg, moveSpeed: 64, radius: 34, aiTimer: 1.4
        )
        enemies.append(boss)
    }

    private func attachMiniHPBar(to node: SKSpriteNode, width: CGFloat, yOffset: CGFloat, color: UIColor) -> (SKShapeNode, SKShapeNode) {
        let bg = SKShapeNode(rectOf: CGSize(width: width, height: 5), cornerRadius: 2.5)
        bg.fillColor = UIColor.black.withAlphaComponent(0.65)
        bg.strokeColor = .clear
        bg.position = CGPoint(x: 0, y: yOffset)
        node.addChild(bg)

        let fill = SKShapeNode(rect: CGRect(x: 0, y: -2.5, width: width, height: 5), cornerRadius: 2.5)
        fill.fillColor = color
        fill.strokeColor = .clear
        fill.position = CGPoint(x: -width / 2, y: 0)
        bg.addChild(fill)
        return (bg, fill)
    }

    // MARK: - Skill Pool & Weighted Selection (Authentic Archero 2 Build Affinity)

    private func queueSkillOffer(_ provider: SkillProviderType) {
        if config.mode == .pvpArena { return }
        if hud.pendingOffer != nil {
            pendingSkillQueue.append(provider)
            return
        }
        presentSkillOfferNow(provider)
    }

    private func presentSkillOfferNow(_ provider: SkillProviderType) {
        let count = provider == .devil ? 2 : 3
        let skills = drawWeightedSkills(provider: provider, count: count)
        guard !skills.isEmpty else { return }

        var devilCosts: [String: Int] = [:]
        if provider == .devil {
            let discount = config.playerStats.activeRuneIds.contains("rn_bls_devil_pact") ? 0.5 : 1.0
            for sk in skills {
                devilCosts[sk.id] = Int(playerBaseMaxHP * sk.rarity.devilHPCostRatio * discount)
            }
        }

        isSimulationPaused = true
        resetJoystick()
        let modal = SkillOfferModal(provider: provider, skills: skills, devilHPCosts: devilCosts)
        DispatchQueue.main.async {
            self.hud.pendingOffer = modal
        }
    }

    private func drawWeightedSkills(provider: SkillProviderType, count: Int) -> [SkillDefinition] {
        let rabbitFoot = config.playerStats.activeRuneIds.contains("rn_bls_rabbit_foot")
        let etchedAffinities = Set(config.playerStats.etchedRuneIds.compactMap { GameCatalog.runeTemplate(for: $0).affinity })

        var candidates = GameCatalog.allSkills.filter { sk in
            sk.providers.contains(provider) && (acquiredSkills[sk.id] ?? 0) < sk.maxStacks
        }
        if candidates.count < count {
            candidates = GameCatalog.allSkills.filter { (acquiredSkills[$0.id] ?? 0) < $0.maxStacks }
        }

        var chosen: [SkillDefinition] = []
        var pool = candidates
        for _ in 0..<min(count, pool.count) {
            let weights: [Double] = pool.map { sk in
                var w: Double
                switch sk.rarity {
                case .fine: w = provider == .valkyrie ? 0.5 : 3.2
                case .rare: w = 2.6
                case .epic: w = rabbitFoot ? 2.5 : 1.5
                case .legendary: w = (provider == .valkyrie || provider == .devil) ? (rabbitFoot ? 2.2 : 1.4) : (rabbitFoot ? 1.1 : 0.55)
                }
                // Archero 2 Build Affinity: choosing same archetype increases its Epic/Legendary chance!
                let affinityStacks = categoryAffinityCounts[sk.category] ?? 0
                if affinityStacks > 0 { w *= (1.0 + Double(affinityStacks) * 0.35) }
                if etchedAffinities.contains(sk.category) { w *= 1.75 }
                return w
            }
            let total = weights.reduce(0, +)
            var roll = Double.random(in: 0..<max(0.01, total))
            var pickedIdx = 0
            for (idx, w) in weights.enumerated() {
                roll -= w
                if roll <= 0 { pickedIdx = idx; break }
            }
            chosen.append(pool.remove(at: pickedIdx))
        }
        return chosen
    }

    private func applySkill(_ skill: SkillDefinition) {
        acquiredSkills[skill.id, default: 0] += 1
        categoryAffinityCounts[skill.category, default: 0] += 1

        switch skill.id {
        case "sk_multishot": modifiers.multishotVolleys += 1
        case "sk_energy_beam": modifiers.energyBeam = true
        case "sk_warriors_soul": modifiers.attackPowerBonus += 0.30
        case "sk_power_trio":
            modifiers.attackPowerBonus += 0.15
            modifiers.attackSpeedBonus += 0.20
            increaseMaxHP(byRatio: 0.20)
        case "sk_soul_of_strength": increaseMaxHP(byRatio: 0.40)
        case "sk_sacred_protection":
            modifiers.sacredProtection = true
            shieldStacks = min(4, shieldStacks + 1)
        case "sk_corrosive_field": modifiers.corrosiveField = true
        case "sk_circle_web":
            modifiers.circleWeb = true
            if orbitOrbs.count < 2 { addOrbitOrb(element: .none); addOrbitOrb(element: .none) }
        case "sk_beam_strike": modifiers.beamStrike = true
        case "sk_sprite_king": addSpriteAlly(kind: "king")
        case "sk_super_meteor": modifiers.superMeteor = true
        case "sk_tracking_eye":
            modifiers.trackingEye = true
            modifiers.globalDMGBonus -= 0.10
        case "sk_diagonal_arrows": modifiers.diagonalPairs += 1
        case "sk_energy_ring": modifiers.energyRing = true
        case "sk_weapon_enchant":
            modifiers.weaponEnchantment = true
            modifiers.attackPowerBonus -= 0.30
        case "sk_wall_pierce": modifiers.wallPiercing = true
        case "sk_atk_increase": modifiers.attackPowerBonus += 0.25
        case "sk_soul_swiftness":
            modifiers.attackSpeedBonus += 0.25
            modifiers.moveSpeedBonus += 0.25
        case "sk_giants_strength":
            modifiers.attackPowerBonus += 0.20
            modifiers.moveSpeedBonus -= 0.12
            modifiers.sizeScale = min(1.35, modifiers.sizeScale * 1.15)
            increaseMaxHP(byRatio: 0.25)
        case "sk_wind_blessing":
            modifiers.moveSpeedBonus += 0.15
            modifiers.dodgeRateBonus += 0.15
            modifiers.sizeScale = max(0.74, modifiers.sizeScale * 0.86)
        case "sk_slow_field": modifiers.slowField = true
        case "sk_revive": modifiers.reviveCharges += 1
        case "sk_super_circle":
            for _ in 0..<4 { addOrbitOrb(element: .none) }
        case "sk_beam_circle":
            addOrbitOrb(element: .none, isBeam: true)
            addOrbitOrb(element: .none, isBeam: true)
        case "sk_twin_strike": modifiers.twinStrike = true
        case "sk_magic_strike": modifiers.magicStrike = true
        case "sk_strike_boost": modifiers.strikeDamageBonus += 0.50
        case "sk_laser_sprite": addSpriteAlly(kind: "laser")
        case "sk_sprite_frenzy":
            modifiers.spriteDamageBonus += 0.50
            modifiers.spriteSpeedBonus += 0.45
        case "sk_meteor_pursuit": modifiers.meteorPursuit = true
        case "sk_chain_meteors": modifiers.chainMeteors = true
        case "sk_super_blaze": modifiers.hasBlaze = true; modifiers.superBlaze = true
        case "sk_super_bolt": modifiers.hasBolt = true; modifiers.superBolt = true
        case "sk_super_freeze": modifiers.hasFreeze = true; modifiers.superFreeze = true
        case "sk_super_venom": modifiers.hasVenom = true; modifiers.superVenom = true
        case "sk_front_arrow":
            modifiers.frontArrows += 1
            modifiers.mainWeaponDMGBonus -= 0.15
        case "sk_ricochet": modifiers.ricochetCount += 1
        case "sk_piercing": modifiers.piercing = true
        case "sk_split_shot": modifiers.splitShot = true
        case "sk_charged_arrow": modifiers.chargedArrow = true
        case "sk_swift_arrow":
            modifiers.attackSpeedBonus += 1.00
            modifiers.globalDMGBonus -= 0.20
            modifiers.swiftArrowDispersion = true
        case "sk_lightwing": modifiers.lightwingChance = min(0.75, modifiers.lightwingChance + 0.32)
        case "sk_stand_strong": modifiers.standStrongEnabled = true
        case "sk_demon_slayer": modifiers.demonSlayerEnabled = true
        case "sk_fountain_life":
            increaseMaxHP(byRatio: 0.15)
            playerHP = playerMaxHP
        case "sk_cloudfooted":
            modifiers.cloudfooted = true
            modifiers.moveSpeedBonus += 0.20
        case "sk_blaze": modifiers.hasBlaze = true
        case "sk_bolt": modifiers.hasBolt = true
        case "sk_freeze": modifiers.hasFreeze = true
        case "sk_venom": modifiers.hasVenom = true
        case "sk_instant_strike": modifiers.instantStrike = true
        case "sk_blitz_strike": modifiers.blitzStrike = true
        case "sk_bomb_sprite": addSpriteAlly(kind: "bomb")
        case "sk_circle_boost": modifiers.circleDamageBonus += 0.50
        case "sk_invincibility_potion": modifiers.potionTypes.insert("potion_invincible")
        case "sk_warriors_breath": modifiers.attackPowerBonus += 0.10
        case "sk_fairys_breath": modifiers.attackSpeedBonus += 0.12
        case "sk_breath_wind": modifiers.moveSpeedBonus += 0.12
        case "sk_restore_hp": healPlayer(amount: playerMaxHP * 0.40)
        case "sk_bounce_wall": modifiers.wallBounces += 1
        case "sk_rear_arrow": modifiers.rearArrows += 1
        case "sk_boss_slayer": modifiers.bossSlayer = true
        case "sk_long_range": modifiers.longRangePower = true
        case "sk_ice_circle": addOrbitOrb(element: .ice); addOrbitOrb(element: .ice)
        case "sk_fire_circle": addOrbitOrb(element: .fire); addOrbitOrb(element: .fire)
        case "sk_vampiric_circle": addOrbitOrb(element: .none, isVampiric: true); addOrbitOrb(element: .none, isVampiric: true)
        case "sk_assault_strike": modifiers.assaultStrike = true
        case "sk_pursuit_strike": modifiers.pursuitStrike = true
        case "sk_flame_sprite": addSpriteAlly(kind: "flame")
        case "sk_ice_sprite": addSpriteAlly(kind: "ice")
        case "sk_lightning_sprite": addSpriteAlly(kind: "lightning")
        case "sk_demonslayer_meteor": modifiers.demonslayerMeteor = true
        case "sk_fiery_path": modifiers.fieryPath = true
        case "sk_frenzy_potion": modifiers.potionTypes.insert("potion_frenzy")
        case "sk_demon_recovery": modifiers.demonRecovery = true
        default: break
        }
    }

    private func increaseMaxHP(byRatio ratio: Double) {
        let add = playerBaseMaxHP * ratio
        playerMaxHP += add
        playerHP = min(playerMaxHP, playerHP + add)
    }

    // MARK: - Helpers & Visual Polish

    private func findNearestEnemy(from point: CGPoint? = nil, excluding: Set<UUID> = [], ignoreWalls: Bool) -> EnemyEntity? {
        let origin = point ?? playerNode.position
        var best: EnemyEntity?
        var bestDist = CGFloat.greatestFiniteMagnitude
        for e in enemies where e.hp > 0 && !excluding.contains(e.id) {
            let d = hypot(e.node.position.x - origin.x, e.node.position.y - origin.y)
            if d < bestDist {
                if !ignoreWalls && lineBlockedByObstacle(from: origin, to: e.node.position) {
                    continue
                }
                bestDist = d
                best = e
            }
        }
        // Fallback if all enemies behind walls
        if best == nil && !ignoreWalls {
            return findNearestEnemy(from: origin, excluding: excluding, ignoreWalls: true)
        }
        return best
    }

    private func lineBlockedByObstacle(from a: CGPoint, to b: CGPoint) -> Bool {
        // Only solid obstacles (stone, brick walls, barrels) block LOS — water & spikes allow sniping across!
        for obs in obstacles where obs.kind.blocksProjectiles {
            for step in stride(from: 0.15, through: 0.85, by: 0.14) {
                let pt = CGPoint(x: a.x + (b.x - a.x) * CGFloat(step), y: a.y + (b.y - a.y) * CGFloat(step))
                if obs.rect.contains(pt) { return true }
            }
        }
        return false
    }

    private func drawLaserFlash(from a: CGPoint, to b: CGPoint, color: UIColor) {
        let path = CGMutablePath()
        path.move(to: a)
        path.addLine(to: b)
        let line = SKShapeNode(path: path)
        line.strokeColor = color
        line.lineWidth = 4.0
        line.zPosition = 28
        fxLayer.addChild(line)
        line.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.14), SKAction.removeFromParent()]))
    }

    private func spawnDamageText(value: Int, customText: String? = nil, at pos: CGPoint, color: UIColor, isCrit: Bool) {
        let label: SKLabelNode
        if let pooled = damageLabelPool.popLast() {
            label = pooled
        } else {
            label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.zPosition = 45
        }

        label.removeAllActions()
        label.text = customText ?? (isCrit ? "\(value)!" : "\(value)")
        label.fontSize = isCrit ? 19 : 13
        label.fontColor = color
        label.alpha = 1.0
        label.setScale(isCrit ? 0.65 : 0.80)
        label.isHidden = false
        let driftX = CGFloat.random(in: -18...18)
        label.position = CGPoint(x: pos.x + CGFloat.random(in: -10...10), y: pos.y + 18)
        if label.parent == nil {
            fxLayer.addChild(label)
        }

        // Eased pop-in overshoot + horizontal fan-out + fade (game-feel + performance-optimization pooling)
        let popIn = SKAction.scale(to: isCrit ? 1.22 : 1.06, duration: 0.08)
        popIn.timingMode = .easeOut
        let settle = SKAction.scale(to: 1.0, duration: 0.08)
        settle.timingMode = .easeOut
        let rise = SKAction.moveBy(x: driftX, y: isCrit ? 38 : 26, duration: 0.44)
        rise.timingMode = .easeOut
        let fade = SKAction.sequence([
            SKAction.wait(forDuration: 0.16),
            SKAction.fadeOut(withDuration: 0.28)
        ])

        label.run(SKAction.sequence([
            SKAction.group([SKAction.sequence([popIn, settle]), rise, fade]),
            SKAction.run { [weak self, weak label] in
                guard let label else { return }
                label.isHidden = true
                label.removeFromParent()
                if let self, self.damageLabelPool.count < self.maxDamageLabelPoolSize {
                    self.damageLabelPool.append(label)
                }
            }
        ]))
    }

    // MARK: - Game-Feel Feedback Engine (Trauma Camera, Hit-Stop, Pooled FX, Squash & Stretch)

    private func triggerFeedback(
        _ tier: FeedbackTier,
        at pos: CGPoint,
        direction: CGVector = .zero,
        color: UIColor = .white,
        allowHitStop: Bool = true
    ) {
        let dirAngle: CGFloat? = hypot(direction.dx, direction.dy) > 0.1 ? atan2(direction.dy, direction.dx) : nil
        switch tier {
        case .small:
            addCameraTrauma(0.10)
            spawnPooledBurst(at: pos, count: 3, color: color, speedRange: 25...65, baseSize: 6, duration: 0.18, directionAngle: nil, spread: .pi * 2)
        case .medium:
            addCameraTrauma(0.32)
            spawnPooledBurst(at: pos, count: 7, color: color, speedRange: 45...120, baseSize: 7.5, duration: 0.24, directionAngle: dirAngle, spread: 1.35)
            if allowHitStop {
                triggerHitStop(duration: 0.036, slowScale: 0.08)
            }
        case .large:
            addCameraTrauma(0.75)
            spawnPooledBurst(at: pos, count: 16, color: color, speedRange: 70...180, baseSize: 9.5, duration: 0.34, directionAngle: nil, spread: .pi * 2)
            if !runtimeReduceCameraMotion {
                cameraZoomOffset = min(0.038, cameraZoomOffset + 0.026)
            }
            if allowHitStop {
                triggerHitStop(duration: 0.075, slowScale: 0.05)
            }
        }
    }

    private func addCameraTrauma(_ amount: Double) {
        guard runtimeShakeStrength > 0.001 else { return }
        cameraTrauma = min(1.0, cameraTrauma + max(0.0, amount))
    }

    private func shakeCamera(intensity: CGFloat) {
        // Legacy wrapper mapped onto the trauma model so all callers compose smoothly
        addCameraTrauma(Double(min(1.0, intensity / 9.0)))
    }

    private func triggerHitStop(duration: Double, slowScale: Double = 0.05) {
        guard duration > 0, !isSimulationPaused, !battleEnded else { return }
        let now = CACurrentMediaTime()
        // Never chain hit-stops during an active freeze (prevents multi-hit lockup)
        if hitStopUntil > now { return }
        hitStopUntil = max(hitStopUntil, now + min(0.12, duration))
        hitStopSlowScale = min(hitStopSlowScale, max(0.0, slowScale))
    }

    private func updateCameraRig(realDT: Double) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        // 1. Frame-rate-independent subtle smooth look-ahead (camera-systems: 1 - exp(-rate * dt))
        let targetPan: CGPoint
        if !runtimeReduceCameraMotion && !isSimulationPaused && !battleEnded {
            let leadX = moveVector.dx * 10.0
            let leadY = moveVector.dy * 10.0
            // Subtle pull toward player offset from arena center, tightly bounded so borders never clip
            let relX = (playerNode.position.x - arenaRect.midX) * 0.035
            let relY = (playerNode.position.y - arenaRect.midY) * 0.025
            targetPan = CGPoint(
                x: max(-12, min(12, -(relX + leadX * 0.45))),
                y: max(-10, min(10, -(relY + leadY * 0.45)))
            )
        } else {
            targetPan = .zero
        }
        let followT = CGFloat(1.0 - exp(-7.5 * realDT))
        cameraPanOffset.x += (targetPan.x - cameraPanOffset.x) * followT
        cameraPanOffset.y += (targetPan.y - cameraPanOffset.y) * followT

        // 2. Smooth zoom-punch settle
        if abs(cameraZoomOffset) > 0.0005 {
            let zoomT = CGFloat(1.0 - exp(-12.0 * realDT))
            cameraZoomOffset += (0 - cameraZoomOffset) * zoomT
        } else {
            cameraZoomOffset = 0
        }

        // 3. Trauma-based smooth sine-layered camera shake (real-time decay)
        var shakeOffset = CGPoint.zero
        var rollAngle: CGFloat = 0
        if cameraTrauma > 0.001 {
            cameraTrauma = max(0.0, cameraTrauma - 1.75 * realDT)
            let shake = cameraTrauma * cameraTrauma * runtimeShakeStrength
            cameraShakeTime += realDT * 28.0
            let sx = 0.6 * sin(cameraShakeTime * 1.1) + 0.4 * sin(cameraShakeTime * 2.3 + 1.3)
            let sy = 0.6 * sin(cameraShakeTime * 1.7 + 2.1) + 0.4 * sin(cameraShakeTime * 2.9 + 0.7)
            let sr = 0.6 * sin(cameraShakeTime * 0.9 + 0.4) + 0.4 * sin(cameraShakeTime * 1.9 + 1.8)
            shakeOffset = CGPoint(x: CGFloat(sx * shake * 11.0), y: CGFloat(sy * shake * 8.0))
            if !runtimeReduceCameraMotion {
                rollAngle = CGFloat(sr * shake * 0.022)
            }
        } else {
            cameraTrauma = 0
        }

        // Compose smooth follow + additive shake + zoom/roll on cameraPivotNode
        cameraPivotNode.position = CGPoint(
            x: center.x + cameraPanOffset.x + shakeOffset.x,
            y: center.y + cameraPanOffset.y + shakeOffset.y
        )
        cameraPivotNode.zRotation = rollAngle
        cameraPivotNode.setScale(1.0 + cameraZoomOffset)
    }

    private func resetCameraAndHitStop() {
        hitStopUntil = 0
        hitStopSlowScale = 1.0
        cameraTrauma = 0
        cameraPanOffset = .zero
        cameraZoomOffset = 0
        cameraPivotNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
        cameraPivotNode.zRotation = 0
        cameraPivotNode.setScale(1.0)
    }

    private func popNodeScale(_ node: SKNode, sx: CGFloat, sy: CGFloat, duration: Double, baseScale: CGFloat = 1.0) {
        let key = "squashPop"
        node.removeAction(forKey: key)
        let squash = SKAction.scaleX(to: baseScale * sx, y: baseScale * sy, duration: duration * 0.30)
        squash.timingMode = .easeOut
        let overshoot = SKAction.scaleX(to: baseScale * 0.96, y: baseScale * 1.04, duration: duration * 0.35)
        overshoot.timingMode = .easeOut
        let rest = SKAction.scaleX(to: baseScale, y: baseScale, duration: duration * 0.35)
        rest.timingMode = .easeOut
        node.run(SKAction.sequence([squash, overshoot, rest]), withKey: key)
    }

    private func spawnPooledBurst(
        at pos: CGPoint,
        count: Int,
        color: UIColor,
        speedRange: ClosedRange<CGFloat>,
        baseSize: CGFloat,
        duration: Double,
        directionAngle: CGFloat?,
        spread: CGFloat
    ) {
        let tex = directionAngle != nil ? SpriteTextureFactory.shared.sparkTexture() : SpriteTextureFactory.shared.particleTexture()
        for _ in 0..<count {
            let p: SKSpriteNode
            if let pooled = particlePool.popLast() {
                p = pooled
            } else {
                p = SKSpriteNode(texture: tex, size: CGSize(width: baseSize, height: baseSize))
                p.zPosition = 32
            }
            p.removeAllActions()
            p.texture = tex
            p.size = directionAngle != nil ? CGSize(width: baseSize * 0.65, height: baseSize * 1.5) : CGSize(width: baseSize, height: baseSize)
            p.color = color
            p.colorBlendFactor = 1.0
            p.alpha = 0.95
            p.setScale(CGFloat.random(in: 0.75...1.2))
            p.position = pos
            p.isHidden = false
            if p.parent == nil {
                fxLayer.addChild(p)
            }

            let angle: CGFloat
            if let baseA = directionAngle {
                angle = baseA + CGFloat.random(in: -spread...spread)
            } else {
                angle = CGFloat.random(in: 0...(2 * .pi))
            }
            p.zRotation = angle - .pi / 2
            let dist = CGFloat.random(in: speedRange) * CGFloat(duration)
            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: duration)
            move.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: duration)
            let shrink = SKAction.scale(to: 0.2, duration: duration)

            p.run(SKAction.sequence([
                SKAction.group([move, fade, shrink]),
                SKAction.run { [weak self, weak p] in
                    guard let p else { return }
                    p.isHidden = true
                    p.removeFromParent()
                    if let self, self.particlePool.count < self.maxParticlePoolSize {
                        self.particlePool.append(p)
                    }
                }
            ]))
        }
    }

    private func emitDamageScreenFlash() {
        // WCAG 2.3.1 photosensitivity cap: at most 3 full-screen flashes per rolling 1-second window
        let now = CACurrentMediaTime()
        recentFlashTimes = recentFlashTimes.filter { now - $0 < 1.0 }
        guard recentFlashTimes.count < 3 else { return }
        recentFlashTimes.append(now)
        DispatchQueue.main.async { [weak self] in
            self?.hud.damageFlashToken += 1
        }
    }

    private func showBanner(_ text: String) {
        DispatchQueue.main.async {
            self.hud.bannerMessage = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            if self?.hud.bannerMessage == text {
                self?.hud.bannerMessage = nil
            }
        }
    }

    private func bossDisplayName(_ arch: EnemyArchetype) -> String {
        switch arch {
        case .bossTroll: return "荒原巨魔领主"
        case .bossNecromancer: return "暗影死灵法师"
        case .bossInferno: return "熔岩炎魔君主"
        case .bossFrostWyrm: return "极寒冰霜巨龙"
        case .bossVoidAngel: return "虚空堕落天使"
        case .bossHydra: return "深海九头蛇"
        case .bossStormTitan: return "雷霆泰坦"
        case .bossCrimsonLord: return "猩红魔尊"
        default: return "首领"
        }
    }

    private func syncHUDImmediate() {
        let activeBoss = enemies.first(where: { $0.isBoss && !$0.isPvPOpponent })
        let activeRival = enemies.first(where: { $0.isPvPOpponent })
        let remaining: Int?
        if config.mode == .sealBattle {
            remaining = max(0, 120 - Int(elapsedTime))
        } else if config.mode == .campaign && config.chapter.format == .timedSurvival {
            remaining = max(0, config.chapter.durationSeconds - Int(elapsedTime))
        } else {
            remaining = nil
        }

        let dps = elapsedTime > 1 ? Int(totalDamageDealt / elapsedTime) : 0
        let skillIds = Array(acquiredSkills.keys).sorted()
        let skillCounts = acquiredSkills

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.hud.currentHP = max(0, self.playerHP)
            self.hud.maxHP = max(1, self.playerMaxHP)
            self.hud.lowHPWarning = self.playerHP > 0 && (self.playerHP / max(1, self.playerMaxHP)) < 0.28
            self.hud.shieldStacks = self.shieldStacks
            self.hud.runLevel = self.runLevel
            self.hud.currentExp = self.currentExp
            self.hud.expToNextLevel = self.expToNext
            self.hud.currentWave = self.currentWave
            self.hud.totalWaves = self.totalWaves
            self.hud.elapsedSeconds = Int(self.elapsedTime)
            self.hud.remainingSeconds = remaining
            self.hud.goldCollected = self.goldCollected
            self.hud.killsCount = self.killsCount
            self.hud.comboCount = self.comboCount
            self.hud.totalDamageDealt = Int(self.totalDamageDealt)
            self.hud.liveDPS = dps
            self.hud.activeSkillIds = skillIds
            self.hud.activeSkillCounts = skillCounts
            if let b = activeBoss {
                self.hud.bossName = self.bossDisplayName(b.archetype)
                self.hud.bossHP = max(0, b.hp)
                self.hud.bossMaxHP = b.maxHP
            } else {
                self.hud.bossName = nil
            }
            if let r = activeRival {
                self.hud.opponentHP = max(0, r.hp)
                self.hud.opponentMaxHP = r.maxHP
            }
        }
    }

    private func finishBattle(victory: Bool) {
        guard !battleEnded else { return }
        battleEnded = true
        isSimulationPaused = true
        resetCameraAndHitStop()
        resetJoystick()
        syncHUDImmediate()
        let wavesDone = victory ? totalWaves : max(0, currentWave - 1)
        onBattleFinished?(victory, wavesDone, totalWaves, killsCount, Int(totalDamageDealt), Int(elapsedTime), goldCollected)
    }
}
