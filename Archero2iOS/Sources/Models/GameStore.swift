import Foundation
import SwiftUI

struct GachaRewardItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let rarity: ItemRarity
    let iconName: String
    let isSTier: Bool
}

@MainActor
final class GameStore: ObservableObject {
    @Published var save: PlayerSaveData
    @Published var toastMessage: String? = nil

    private let saveURL: URL
    private let backupURL: URL
    private let tempURL: URL
    private var refuseOverwriteNewerSave = false

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.saveURL = docs.appendingPathComponent("archero2_save_v1.json")
        self.backupURL = docs.appendingPathComponent("archero2_save_v1.json.bak")
        self.tempURL = docs.appendingPathComponent("archero2_save_v1.json.tmp")

        var loadedFromBackup = false
        var refusedNewer = false
        if let result = Self.loadDefensively(primary: saveURL, backup: backupURL) {
            self.save = result.data
            loadedFromBackup = result.usedBackup
            refusedNewer = result.refusedNewer
        } else {
            self.save = Self.makeStarterSave()
        }
        self.refuseOverwriteNewerSave = refusedNewer

        ensureDefaults()
        refreshEnergy()
        syncAudioSettings()

        if loadedFromBackup {
            showToast("主存档异常，已自动从备份恢复进度")
        } else if refusedNewer {
            showToast("检测到更高版本存档，当前以只读模式保护原存档")
        }
    }

    private struct SaveLoadResult {
        let data: PlayerSaveData
        let usedBackup: Bool
        let refusedNewer: Bool
    }

    private static func loadDefensively(primary: URL, backup: URL) -> SaveLoadResult? {
        let decoder = JSONDecoder()
        for (idx, url) in [primary, backup].enumerated() {
            guard FileManager.default.fileExists(atPath: url.path),
                  let raw = try? Data(contentsOf: url),
                  var decoded = try? decoder.decode(PlayerSaveData.self, from: raw) else {
                continue
            }
            if decoded.saveVersion > PlayerSaveData.currentSaveVersion {
                return SaveLoadResult(data: makeStarterSave(), usedBackup: false, refusedNewer: true)
            }
            if decoded.saveVersion < PlayerSaveData.currentSaveVersion {
                decoded = migrateSave(decoded)
            }
            return SaveLoadResult(data: decoded, usedBackup: idx == 1, refusedNewer: false)
        }
        return nil
    }

    private static func migrateSave(_ data: PlayerSaveData) -> PlayerSaveData {
        var migrated = data
        var v = migrated.saveVersion
        while v < PlayerSaveData.currentSaveVersion {
            switch v {
            case 1:
                // v1 -> v2: clamp new audio & accessibility settings into safe ranges
                migrated.sfxVolume = min(1.0, max(0.0, migrated.sfxVolume))
                migrated.shakeStrength = min(1.0, max(0.0, migrated.shakeStrength))
            default:
                break
            }
            v += 1
            migrated.saveVersion = v
        }
        return migrated
    }

    // MARK: - Starter Account (Playable Immediately with Rich Starter Kit)

    private static func makeStarterSave() -> PlayerSaveData {
        var s = PlayerSaveData()

        // Starter gear: 1 Rare Beam Staff (Echo) + Fine Armor/Boots + Normal Crossbow & Claws so user can test all 3 builds right away!
        let staff = EquipmentItem(templateId: "eq_echo_weapon", rarity: .rare)
        let bow = EquipmentItem(templateId: "eq_destruction_weapon", rarity: .fine)
        let claws = EquipmentItem(templateId: "eq_decisiveness_weapon", rarity: .fine)
        let armor = EquipmentItem(templateId: "eq_echo_armor", rarity: .fine)
        let amulet = EquipmentItem(templateId: "eq_echo_amulet", rarity: .fine)
        let ring = EquipmentItem(templateId: "eq_echo_ring", rarity: .normal)
        let helmet = EquipmentItem(templateId: "eq_echo_helmet", rarity: .normal)
        let boots = EquipmentItem(templateId: "eq_echo_boots", rarity: .normal)

        s.equipmentInventory = [staff, bow, claws, armor, amulet, ring, helmet, boots]
        s.equippedGearIds = [
            GearSlot.weapon.rawValue: staff.id,
            GearSlot.armor.rawValue: armor.id,
            GearSlot.amulet.rawValue: amulet.id,
            GearSlot.ring.rawValue: ring.id,
            GearSlot.helmet.rawValue: helmet.id,
            GearSlot.boots.rawValue: boots.id
        ]

        // Starter runes across categories
        let rn1 = RuneItem(templateId: "rn_enh_sharp_arrow", rarity: .rare)
        let rn2 = RuneItem(templateId: "rn_abi_sword_summon", rarity: .rare)
        let rn3 = RuneItem(templateId: "rn_bls_rabbit_foot", rarity: .rare)
        let rn4 = RuneItem(templateId: "rn_etc_echo_arrow", rarity: .rare)
        s.runeInventory = [rn1, rn2, rn3, rn4]
        s.equippedEnhancementRuneIds = [rn1.id]
        s.equippedAbilityRuneIds = [rn2.id]
        s.equippedBlessingRuneIds = [rn3.id]
        s.equippedEtchedRuneIds = [rn4.id]

        // Heroes
        for hero in GameCatalog.heroTemplates {
            let isAlex = hero.id == "hero_alex"
            s.heroProgress[hero.id] = HeroProgress(unlocked: isAlex, level: 1, stars: isAlex ? 1 : 0, shards: isAlex ? 0 : 5)
        }
        s.activeHeroId = "hero_alex"

        // Talent Cards
        s.talentCardStars["tl_glory"] = 1
        s.talentCardStars["tl_power"] = 1
        s.talentCardStars["tl_vitality"] = 1

        // Artifacts
        for art in GameCatalog.artifactTemplates {
            let isStarter = art.id == "art_feather"
            s.artifactProgress[art.id] = ArtifactProgress(unlocked: isStarter, stars: isStarter ? 1 : 0, shards: 0)
        }

        s.dailyTasks = GameCatalog.defaultDailyTasks()
        return s
    }

    private func ensureDefaults() {
        if save.dailyTasks.isEmpty {
            save.dailyTasks = GameCatalog.defaultDailyTasks()
        }
        for hero in GameCatalog.heroTemplates where save.heroProgress[hero.id] == nil {
            save.heroProgress[hero.id] = HeroProgress(unlocked: hero.id == "hero_alex", level: 1, stars: hero.id == "hero_alex" ? 1 : 0, shards: 0)
        }
        for art in GameCatalog.artifactTemplates where save.artifactProgress[art.id] == nil {
            save.artifactProgress[art.id] = ArtifactProgress(unlocked: false, stars: 0, shards: 0)
        }
    }

    func persist() {
        guard !refuseOverwriteNewerSave else { return }
        save.saveVersion = PlayerSaveData.currentSaveVersion
        guard let data = try? JSONEncoder().encode(save) else { return }
        let fm = FileManager.default
        do {
            try data.write(to: tempURL, options: .atomic)
            if fm.fileExists(atPath: saveURL.path) {
                if fm.fileExists(atPath: backupURL.path) {
                    try? fm.removeItem(at: backupURL)
                }
                try? fm.moveItem(at: saveURL, to: backupURL)
            }
            try fm.moveItem(at: tempURL, to: saveURL)
        } catch {
            try? data.write(to: saveURL, options: .atomic)
        }
    }

    func syncAudioSettings() {
        SoundManager.shared.isSoundEnabled = save.soundEnabled
        SoundManager.shared.sfxVolume = save.sfxVolume
        SoundManager.shared.isHapticsEnabled = save.hapticsEnabled
    }

    func showToast(_ message: String) {
        toastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            if self?.toastMessage == message {
                self?.toastMessage = nil
            }
        }
    }

    // MARK: - Energy Regeneration (1 energy per 12 min)

    func refreshEnergy() {
        let now = Date()
        let elapsed = now.timeIntervalSince(save.lastEnergyUpdate)
        let ticks = Int(elapsed / 720.0)
        if ticks > 0 {
            save.energy = min(save.maxEnergy, save.energy + ticks)
            save.lastEnergyUpdate = save.lastEnergyUpdate.addingTimeInterval(Double(ticks) * 720.0)
            persist()
        }
    }

    func refillEnergyFree() {
        save.energy = save.maxEnergy
        save.lastEnergyUpdate = Date()
        SoundManager.shared.play(.heal)
        showToast("体力已恢复至满值 \(save.maxEnergy)/\(save.maxEnergy)")
        persist()
    }

    // MARK: - Computed Combat Stats

    func equippedItem(for slot: GearSlot) -> EquipmentItem? {
        guard let id = save.equippedGearIds[slot.rawValue] else { return nil }
        return save.equipmentInventory.first(where: { $0.id == id })
    }

    func slotLevel(for slot: GearSlot) -> Int {
        save.slotLevels[slot.rawValue] ?? 1
    }

    func slotScrolls(for slot: GearSlot) -> Int {
        save.slotScrolls[slot.rawValue] ?? 0
    }

    var unlockedEtchedSlotCount: Int {
        let coreRunes = (save.equippedEnhancementRuneIds + save.equippedAbilityRuneIds + save.equippedBlessingRuneIds)
            .compactMap { id in save.runeInventory.first(where: { $0.id == id }) }
        guard !coreRunes.isEmpty else { return 1 }
        let epicCount = coreRunes.filter { $0.rarity >= .epic }.count
        let legCount = coreRunes.filter { $0.rarity >= .legendary }.count
        if legCount >= 6 { return 3 }
        if epicCount >= 4 { return 2 }
        return 1
    }

    func computePlayerStats() -> ComputedPlayerStats {
        let heroTpl = GameCatalog.heroTemplate(for: save.activeHeroId)
        let heroProg = save.heroProgress[save.activeHeroId] ?? HeroProgress(unlocked: true, level: 1, stars: 1, shards: 0)

        var atk = heroTpl.baseATK * (1.0 + Double(heroProg.level - 1) * 0.08) * (1.0 + Double(max(0, heroProg.stars - 1)) * 0.15)
        var hp = heroTpl.baseHP * (1.0 + Double(heroProg.level - 1) * 0.08) * (1.0 + Double(max(0, heroProg.stars - 1)) * 0.15)
        var critRate = 0.08
        var critMult = 1.85
        var moveSpeed = 205.0
        var attackSpeedBonus = 0.0
        var dodgeRate = 0.04
        var dmgReduction = 0.0

        // Resonance heroes contribute 25% of their base stats + passive flags
        for resId in save.resonanceHeroIds where resId != save.activeHeroId {
            let tpl = GameCatalog.heroTemplate(for: resId)
            atk += tpl.baseATK * 0.25
            hp += tpl.baseHP * 0.25
        }

        // Equipment stats (Shared Slot Leveling!)
        var weaponArchetype: WeaponArchetype = .beamStaff
        var weaponSet: GearSetType = .echo
        var weaponRarity: ItemRarity = .normal
        var armorRarity: ItemRarity = .normal
        var armorSet: GearSetType? = nil

        for slot in GearSlot.allCases {
            if let item = equippedItem(for: slot) {
                let val = item.statValue(slotLevel: slotLevel(for: slot))
                if slot.isAttackSlot {
                    atk += val
                } else {
                    hp += val
                }
                if slot == .weapon {
                    weaponArchetype = item.template.setType.weaponArchetype
                    weaponSet = item.template.setType
                    weaponRarity = item.rarity
                }
                if slot == .armor {
                    armorRarity = item.rarity
                    armorSet = item.template.setType
                }
            }
        }

        // Runes stats
        let equippedRuneUUIDs = save.equippedEnhancementRuneIds + save.equippedAbilityRuneIds + save.equippedBlessingRuneIds + save.equippedEtchedRuneIds
        let equippedRunes = equippedRuneUUIDs.compactMap { id in save.runeInventory.first(where: { $0.id == id }) }
        var activeRuneIds: [String] = []
        var etchedRuneIds: [String] = []

        for rune in equippedRunes {
            atk += rune.atkBonus
            hp += rune.hpBonus
            activeRuneIds.append(rune.templateId)
            if rune.template.category == .etched {
                etchedRuneIds.append(rune.templateId)
            }
            if rune.templateId == "rn_bls_lucky_shadow" {
                dodgeRate += 0.10
                critRate += 0.08
            } else if rune.templateId == "rn_bls_guardian" {
                dmgReduction += 0.12
            } else if rune.templateId == "rn_abi_arrow_rain" {
                attackSpeedBonus += 0.10
            }
        }

        // Talent Cards
        atk += Double(save.talentCardStars["tl_power"] ?? 0) * 35
        hp += Double(save.talentCardStars["tl_vitality"] ?? 0) * 180
        attackSpeedBonus += Double(save.talentCardStars["tl_agility"] ?? 0) * 0.04
        moveSpeed *= (1.0 + Double(save.talentCardStars["tl_swift"] ?? 0) * 0.04)
        critRate += Double(save.talentCardStars["tl_crit"] ?? 0) * 0.025
        dmgReduction += Double(save.talentCardStars["tl_iron"] ?? 0) * 0.025
        dodgeRate += Double(save.talentCardStars["tl_dodge"] ?? 0) * 0.02

        // Artifacts
        for art in GameCatalog.artifactTemplates {
            if let prog = save.artifactProgress[art.id], prog.unlocked {
                let mult = 1.0 + Double(max(0, prog.stars - 1)) * 0.35
                atk += art.atkBonusBase * mult
                hp += art.hpBonusBase * mult
                critRate += (art.critBonusPercent / 100.0) * mult
            }
        }

        // Hero innate stat bonuses
        let allHeroIds = [save.activeHeroId] + save.resonanceHeroIds
        if allHeroIds.contains("hero_alex") { critRate += 0.08 }
        if allHeroIds.contains("hero_nyanja") { moveSpeed *= 1.14 }
        if allHeroIds.contains("hero_wukong") { critRate += 0.15; critMult += 0.40 }

        // Weapon archetype bonuses
        if weaponArchetype == .claws {
            critRate += 0.15
            critMult += 0.30
        }

        let power = Int((atk * 3.8 + hp * 0.52) * (1.0 + critRate * 0.9 + attackSpeedBonus * 0.5))

        return ComputedPlayerStats(
            baseATK: atk.rounded(),
            baseMaxHP: hp.rounded(),
            baseCritRate: min(0.75, critRate),
            baseCritMultiplier: critMult,
            baseMoveSpeed: moveSpeed,
            baseAttackSpeedBonus: attackSpeedBonus,
            baseDodgeRate: min(0.50, dodgeRate),
            baseDamageReduction: min(0.45, dmgReduction),
            weaponArchetype: weaponArchetype,
            weaponSet: weaponSet,
            weaponRarity: weaponRarity,
            armorRarity: armorRarity,
            armorSet: armorSet,
            activeHeroId: save.activeHeroId,
            resonanceHeroIds: save.resonanceHeroIds,
            activeRuneIds: activeRuneIds,
            etchedRuneIds: etchedRuneIds,
            startingSkillBonus: (save.talentCardStars["tl_glory"] ?? 0) > 0,
            combatPower: power
        )
    }

    // MARK: - Equipment Management & Shared Slot Leveling

    func equip(_ item: EquipmentItem) {
        save.equippedGearIds[item.template.slot.rawValue] = item.id
        SoundManager.shared.play(.buttonTap)
        persist()
    }

    func upgradeSlotCost(for slot: GearSlot) -> (gold: Int, scrolls: Int) {
        let lvl = slotLevel(for: slot)
        return (gold: 400 + lvl * 350, scrolls: 3 + lvl * 2)
    }

    @discardableResult
    func upgradeSlot(_ slot: GearSlot) -> Bool {
        let cost = upgradeSlotCost(for: slot)
        guard save.gold >= cost.gold, slotScrolls(for: slot) >= cost.scrolls else {
            showToast("金币或部位卷轴不足")
            return false
        }
        save.gold -= cost.gold
        save.slotScrolls[slot.rawValue] = slotScrolls(for: slot) - cost.scrolls
        save.slotLevels[slot.rawValue] = slotLevel(for: slot) + 1
        incrementTask("dt_upgrade", by: 1)
        SoundManager.shared.play(.levelUp)
        SoundManager.shared.haptic(.medium)
        persist()
        return true
    }

    // MARK: - Blacksmith Fusion (Archero 2 Exact Rules)

    func canFuse(item: EquipmentItem) -> Bool {
        let maxR = item.rarity.maxAllowedRarity(isSTier: item.isSTier)
        guard item.rarity < maxR, item.rarity.nextRarity != nil else { return false }
        return fusionMaterials(for: item).count >= requiredFodderCount(for: item.rarity)
    }

    func requiredFodderCount(for rarity: ItemRarity) -> Int {
        switch rarity {
        case .normal, .fine, .rare: return 2 // 3 identical
        case .epic, .epicPlus1: return 1     // +1 same-slot Epic fodder
        case .epicPlus2: return 1            // +1 exact Epic+2 or Epic duplicate
        case .legendary, .legendaryPlus1, .legendaryPlus2: return 1
        case .legendaryPlus3: return 1       // S-tier Mythic fusion
        case .mythic: return 1               // S-tier Chaotic fusion
        case .chaotic: return 99
        }
    }

    func fusionMaterials(for target: EquipmentItem) -> [EquipmentItem] {
        let equippedSet = Set(save.equippedGearIds.values)
        return save.equipmentInventory.filter { candidate in
            guard candidate.id != target.id else { return false }
            guard !equippedSet.contains(candidate.id) else { return false }
            // Protect S-tier gear from being used as fodder for non-S gear
            if candidate.isSTier && !target.isSTier { return false }

            switch target.rarity {
            case .normal, .fine, .rare:
                return candidate.templateId == target.templateId && candidate.rarity == target.rarity
            case .epic, .epicPlus1:
                return candidate.template.slot == target.template.slot && candidate.rarity == .epic
            case .epicPlus2:
                return candidate.templateId == target.templateId && candidate.rarity >= .epic
            case .legendary, .legendaryPlus1, .legendaryPlus2:
                return candidate.template.slot == target.template.slot && candidate.rarity >= .legendary
            case .legendaryPlus3, .mythic:
                return candidate.templateId == target.templateId && candidate.rarity >= .epic
            case .chaotic:
                return false
            }
        }
    }

    @discardableResult
    func fuseItem(_ target: EquipmentItem) -> Bool {
        guard let next = target.rarity.nextRarity,
              target.rarity < target.rarity.maxAllowedRarity(isSTier: target.isSTier) else {
            return false
        }
        let needed = requiredFodderCount(for: target.rarity)
        let mats = Array(fusionMaterials(for: target).prefix(needed))
        guard mats.count >= needed else {
            showToast("合成材料不足")
            return false
        }

        let removeIds = Set(mats.map(\.id))
        save.equipmentInventory.removeAll { removeIds.contains($0.id) }
        if let idx = save.equipmentInventory.firstIndex(where: { $0.id == target.id }) {
            save.equipmentInventory[idx].rarity = next
        }
        SoundManager.shared.play(.chestOpen)
        SoundManager.shared.haptic(.heavy)
        showToast("合成成功！\(target.template.name) 升阶为【\(next.displayName)】")
        persist()
        return true
    }

    func quickFuseAllLowRarity() -> Int {
        var fusedCount = 0
        var didFuse = true
        while didFuse {
            didFuse = false
            for item in save.equipmentInventory where item.rarity <= .rare {
                if canFuse(item: item) {
                    if fuseItem(item) {
                        fusedCount += 1
                        didFuse = true
                        break
                    }
                }
            }
        }
        if fusedCount == 0 {
            showToast("当前没有可一键合成的普通/精良/稀有装备")
        } else {
            showToast("一键合成完成，共进阶 \(fusedCount) 件装备！")
        }
        return fusedCount
    }

    // MARK: - Rune Management & Fusion

    func isRuneEquipped(_ rune: RuneItem) -> Bool {
        save.equippedEnhancementRuneIds.contains(rune.id) ||
        save.equippedAbilityRuneIds.contains(rune.id) ||
        save.equippedBlessingRuneIds.contains(rune.id) ||
        save.equippedEtchedRuneIds.contains(rune.id)
    }

    func toggleEquipRune(_ rune: RuneItem) {
        let cat = rune.template.category
        switch cat {
        case .enhancement:
            toggleRuneInList(&save.equippedEnhancementRuneIds, rune: rune, maxSlots: 4)
        case .ability:
            toggleRuneInList(&save.equippedAbilityRuneIds, rune: rune, maxSlots: 4)
        case .blessing:
            toggleRuneInList(&save.equippedBlessingRuneIds, rune: rune, maxSlots: 2)
        case .etched:
            toggleRuneInList(&save.equippedEtchedRuneIds, rune: rune, maxSlots: unlockedEtchedSlotCount)
        }
        SoundManager.shared.play(.buttonTap)
        persist()
    }

    private func toggleRuneInList(_ list: inout [UUID], rune: RuneItem, maxSlots: Int) {
        if let idx = list.firstIndex(of: rune.id) {
            list.remove(at: idx)
            return
        }
        // Prevent duplicate template equipped in same category
        if let dupIdx = list.firstIndex(where: { id in
            save.runeInventory.first(where: { $0.id == id })?.templateId == rune.templateId
        }) {
            list[dupIdx] = rune.id
            return
        }
        if list.count < maxSlots {
            list.append(rune.id)
        } else if !list.isEmpty {
            list[list.count - 1] = rune.id
        }
    }

    func quickFuseRunes() -> Int {
        var count = 0
        var didFuse = true
        while didFuse {
            didFuse = false
            let groups = Dictionary(grouping: save.runeInventory) { "\($0.templateId)_\($0.rarity.rawValue)" }
            for (_, items) in groups {
                guard items.count >= 3, let first = items.first, let next = first.rarity.nextRarity, first.rarity < .mythic else { continue }
                // Prefer keeping an equipped copy
                let sorted = items.sorted { isRuneEquipped($0) && !isRuneEquipped($1) }
                let keep = sorted[0]
                let fodderIds = Set(sorted[1...2].map(\.id))
                save.runeInventory.removeAll { fodderIds.contains($0.id) }
                save.equippedEnhancementRuneIds.removeAll { fodderIds.contains($0) }
                save.equippedAbilityRuneIds.removeAll { fodderIds.contains($0) }
                save.equippedBlessingRuneIds.removeAll { fodderIds.contains($0) }
                save.equippedEtchedRuneIds.removeAll { fodderIds.contains($0) }
                if let idx = save.runeInventory.firstIndex(where: { $0.id == keep.id }) {
                    save.runeInventory[idx].rarity = next
                }
                count += 1
                didFuse = true
                break
            }
        }
        if count > 0 {
            SoundManager.shared.play(.chestOpen)
            showToast("符文合成成功，共进阶 \(count) 枚符文！")
            persist()
        } else {
            showToast("需要 3 枚同品质同名符文才可合成")
        }
        return count
    }

    func enchantRune(_ rune: RuneItem) {
        let cost = 2 + rune.enchantLevel * 2
        guard save.enchantStones >= cost else {
            showToast("附魔石不足（需要 \(cost)）")
            return
        }
        guard let idx = save.runeInventory.firstIndex(where: { $0.id == rune.id }) else { return }
        save.enchantStones -= cost
        save.runeInventory[idx].enchantLevel += 1
        SoundManager.shared.play(.levelUp)
        showToast("\(rune.template.name) 附魔强化至 +\(save.runeInventory[idx].enchantLevel)")
        persist()
    }

    // MARK: - Rune Ruins 3×3 Shovel Mini-Game

    func digRuneTile() -> RuneItem? {
        guard save.runeShovels >= 1 else {
            showToast("符文铲不足，可在商店购买或挑战通天塔获取")
            return nil
        }
        save.runeShovels -= 1
        incrementTask("dt_chest", by: 1)

        let roll = Double.random(in: 0...1)
        let rarity: ItemRarity
        if roll < 0.06 { rarity = .legendary }
        else if roll < 0.28 { rarity = .epic }
        else if roll < 0.65 { rarity = .rare }
        else { rarity = .fine }

        let pool = GameCatalog.runeTemplates
        let chosen = pool.randomElement()!
        let newRune = RuneItem(templateId: chosen.id, rarity: rarity)
        save.runeInventory.append(newRune)
        SoundManager.shared.play(rarity >= .epic ? .chestOpen : .coin)
        persist()
        return newRune
    }

    // MARK: - Heroes, Resonance, Talents & Artifacts

    func unlockOrUpgradeHero(_ hero: HeroTemplate) {
        var prog = save.heroProgress[hero.id] ?? HeroProgress(unlocked: false, level: 1, stars: 0, shards: 0)
        if !prog.unlocked {
            guard save.gems >= hero.unlockCostGems else {
                showToast("钻石不足（需要 \(hero.unlockCostGems) 钻）")
                return
            }
            save.gems -= hero.unlockCostGems
            prog.unlocked = true
            prog.level = 1
            prog.stars = 1
            save.heroProgress[hero.id] = prog
            SoundManager.shared.play(.chestOpen)
            showToast("解锁英雄【\(hero.name)】！")
            persist()
        } else {
            let goldCost = 800 + prog.level * 500
            guard save.gold >= goldCost else {
                showToast("升级英雄需要 \(goldCost) 金币")
                return
            }
            save.gold -= goldCost
            prog.level += 1
            if prog.level % 5 == 0 { prog.stars = min(5, prog.stars + 1) }
            save.heroProgress[hero.id] = prog
            SoundManager.shared.play(.levelUp)
            persist()
        }
    }

    func selectActiveHero(_ heroId: String) {
        guard save.heroProgress[heroId]?.unlocked == true else { return }
        save.activeHeroId = heroId
        save.resonanceHeroIds.removeAll { $0 == heroId }
        SoundManager.shared.play(.buttonTap)
        persist()
    }

    func toggleResonanceHero(_ heroId: String) {
        guard heroId != save.activeHeroId, save.heroProgress[heroId]?.unlocked == true else { return }
        if let idx = save.resonanceHeroIds.firstIndex(of: heroId) {
            save.resonanceHeroIds.remove(at: idx)
        } else {
            if save.resonanceHeroIds.count >= 2 {
                save.resonanceHeroIds.removeFirst()
            }
            save.resonanceHeroIds.append(heroId)
        }
        SoundManager.shared.play(.buttonTap)
        persist()
    }

    var nextTalentDrawCost: Int {
        let totalStars = save.talentCardStars.values.reduce(0, +)
        return 1200 + totalStars * 450
    }

    func drawTalentCard() -> TalentCardTemplate? {
        let cost = nextTalentDrawCost
        guard save.gold >= cost else {
            showToast("金币不足（需要 \(cost)）")
            return nil
        }
        let available = GameCatalog.talentCards.filter { (save.talentCardStars[$0.id] ?? 0) < $0.maxStars }
        guard let picked = available.randomElement() else {
            showToast("全部天赋卡片已满星！")
            return nil
        }
        save.gold -= cost
        save.talentCardStars[picked.id] = (save.talentCardStars[picked.id] ?? 0) + 1
        incrementTask("dt_upgrade", by: 1)
        SoundManager.shared.play(.levelUp)
        SoundManager.shared.haptic(.medium)
        persist()
        return picked
    }

    func pullArtifactWish() -> GachaRewardItem? {
        if save.wishCoins >= 1 {
            save.wishCoins -= 1
        } else if save.gems >= 200 {
            save.gems -= 200
        } else {
            showToast("祈愿币或钻石不足")
            return nil
        }

        save.gachaPity.wishArtifactPity += 1
        let roll = Double.random(in: 0...1)
        let targetRarity: ItemRarity
        if save.gachaPity.wishArtifactPity >= 20 || roll < 0.05 {
            targetRarity = .mythic
            save.gachaPity.wishArtifactPity = 0
        } else if roll < 0.22 {
            targetRarity = .legendary
        } else if roll < 0.58 {
            targetRarity = .epic
        } else {
            targetRarity = .rare
        }

        let pool = GameCatalog.artifactTemplates.filter { $0.rarity == targetRarity }
        let chosen = (pool.isEmpty ? GameCatalog.artifactTemplates : pool).randomElement()!
        var prog = save.artifactProgress[chosen.id] ?? ArtifactProgress(unlocked: false, stars: 0, shards: 0)
        if !prog.unlocked {
            prog.unlocked = true
            prog.stars = 1
        } else {
            prog.shards += 10
            if prog.shards >= prog.stars * 10 {
                prog.shards -= prog.stars * 10
                prog.stars = min(5, prog.stars + 1)
            }
        }
        save.artifactProgress[chosen.id] = prog
        incrementTask("dt_chest", by: 1)
        SoundManager.shared.play(.chestOpen)
        persist()

        return GachaRewardItem(
            title: chosen.name,
            subtitle: "圣物 · \(prog.stars)星",
            rarity: chosen.rarity,
            iconName: chosen.iconName,
            isSTier: chosen.rarity >= .mythic
        )
    }

    // MARK: - Shop Gacha Chests (Silver / Obsidian / Chromatic / Mythstone Rate-Up with Authentic Pity!)

    enum ChestType: String {
        case silver, obsidian, chromatic, mythstone
    }

    func openChest(_ type: ChestType, count: Int) -> [GachaRewardItem] {
        var results: [GachaRewardItem] = []

        // Payment check
        switch type {
        case .silver:
            let gemCost = count * 60
            if save.silverKeys >= count {
                save.silverKeys -= count
            } else if save.gems >= gemCost {
                save.gems -= gemCost
            } else {
                showToast("银钥匙或钻石不足")
                return []
            }
        case .obsidian:
            let gemCost = count * 180
            if save.obsidianKeys >= count {
                save.obsidianKeys -= count
            } else if save.gems >= gemCost {
                save.gems -= gemCost
            } else {
                showToast("黑曜石钥匙或钻石不足")
                return []
            }
        case .chromatic:
            let gemCost = count == 10 ? 2600 : count * 300
            if save.chromaticKeys >= count {
                save.chromaticKeys -= count
            } else if save.gems >= gemCost {
                save.gems -= gemCost
            } else {
                showToast("炫彩钥匙或钻石不足")
                return []
            }
        case .mythstone:
            let gemCost = count == 10 ? 2600 : count * 300
            if save.chromaticKeys >= count {
                save.chromaticKeys -= count
            } else if save.gems >= gemCost {
                save.gems -= gemCost
            } else {
                showToast("星耀石钥匙或钻石不足")
                return []
            }
        }

        let normalTemplates = GameCatalog.equipmentTemplates.filter { !$0.setType.isSTier }
        let sTemplates = GameCatalog.equipmentTemplates.filter { $0.setType.isSTier }
        let featuredSTemplates = GameCatalog.equipmentTemplates.filter { $0.setType == save.gachaPity.mythstoneFeaturedSet }

        for _ in 0..<count {
            let pickedTemplate: EquipmentTemplate
            let rarity: ItemRarity

            switch type {
            case .silver:
                pickedTemplate = normalTemplates.randomElement()!
                let r = Double.random(in: 0...1)
                rarity = r < 0.15 ? .rare : (r < 0.55 ? .fine : .normal)

            case .obsidian:
                save.gachaPity.obsidianEpicPity += 1
                if save.gachaPity.obsidianEpicPity >= 10 || Double.random(in: 0...1) < 0.12 {
                    save.gachaPity.obsidianEpicPity = 0
                    rarity = .epic
                } else {
                    rarity = Double.random(in: 0...1) < 0.55 ? .rare : .fine
                }
                pickedTemplate = normalTemplates.randomElement()!

            case .chromatic:
                save.gachaPity.chromaticEpicPity += 1
                save.gachaPity.chromaticSPity += 1
                if save.gachaPity.chromaticSPity >= 50 || Double.random(in: 0...1) < 0.035 {
                    save.gachaPity.chromaticSPity = 0
                    save.gachaPity.chromaticEpicPity = 0
                    rarity = .epic
                    pickedTemplate = sTemplates.randomElement()!
                } else if save.gachaPity.chromaticEpicPity >= 10 || Double.random(in: 0...1) < 0.16 {
                    save.gachaPity.chromaticEpicPity = 0
                    rarity = .epic
                    pickedTemplate = normalTemplates.randomElement()!
                } else {
                    rarity = Double.random(in: 0...1) < 0.65 ? .rare : .fine
                    pickedTemplate = normalTemplates.randomElement()!
                }

            case .mythstone:
                save.gachaPity.mythstoneEpicPity += 1
                save.gachaPity.mythstoneSPity += 1
                if save.gachaPity.mythstoneSPity >= 50 || Double.random(in: 0...1) < 0.045 {
                    save.gachaPity.mythstoneSPity = 0
                    save.gachaPity.mythstoneEpicPity = 0
                    rarity = .epic
                    pickedTemplate = (featuredSTemplates.isEmpty ? sTemplates : featuredSTemplates).randomElement()!
                } else if save.gachaPity.mythstoneEpicPity >= 10 || Double.random(in: 0...1) < 0.18 {
                    save.gachaPity.mythstoneEpicPity = 0
                    rarity = .epic
                    pickedTemplate = normalTemplates.randomElement()!
                } else {
                    rarity = Double.random(in: 0...1) < 0.68 ? .rare : .fine
                    pickedTemplate = normalTemplates.randomElement()!
                }
            }

            let newItem = EquipmentItem(templateId: pickedTemplate.id, rarity: rarity)
            save.equipmentInventory.append(newItem)
            results.append(GachaRewardItem(
                title: pickedTemplate.name,
                subtitle: "\(pickedTemplate.slot.displayName) · \(pickedTemplate.setType.displayName)套",
                rarity: rarity,
                iconName: pickedTemplate.slot.iconName,
                isSTier: pickedTemplate.setType.isSTier
            ))
        }

        incrementTask("dt_chest", by: count)
        SoundManager.shared.play(.chestOpen)
        SoundManager.shared.haptic(.heavy)
        persist()
        return results
    }

    func rotateMythstoneSet() {
        let sSets: [GearSetType] = [.oracle, .dragoon, .griffin]
        if let idx = sSets.firstIndex(of: save.gachaPity.mythstoneFeaturedSet) {
            save.gachaPity.mythstoneFeaturedSet = sSets[(idx + 1) % sSets.count]
        } else {
            save.gachaPity.mythstoneFeaturedSet = .oracle
        }
        SoundManager.shared.play(.buttonTap)
        persist()
    }

    func buyShovels(count: Int, gemCost: Int) {
        guard save.gems >= gemCost else {
            showToast("钻石不足")
            return
        }
        save.gems -= gemCost
        save.runeShovels += count
        SoundManager.shared.play(.coin)
        showToast("已购入 \(count) 把符文铲")
        persist()
    }

    func claimDailyFreePack() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())
        if save.dailyGiftClaimedDay == today {
            showToast("今日免费补给已领取")
            return
        }
        save.dailyGiftClaimedDay = today
        save.gems += 500
        save.gold += 8000
        save.chromaticKeys += 2
        save.runeShovels += 5
        save.wishCoins += 2
        save.energy = save.maxEnergy
        save.towerTickets = max(save.towerTickets, 6)
        save.arenaTickets = max(save.arenaTickets, 5)
        save.sealAttemptsLeft = 2
        save.goldCaveAttemptsLeft = 2
        SoundManager.shared.play(.chestOpen)
        showToast("领取每日豪礼：500钻 + 8000金币 + 钥匙与铲子！")
        persist()
    }

    func grantSandboxDevPack() {
        save.gold += 100_000
        save.gems += 15_000
        save.chromaticKeys += 20
        save.wishCoins += 15
        save.runeShovels += 25
        save.enchantStones += 50
        save.energy = save.maxEnergy
        save.unlockedChapter = GameCatalog.chapters.count
        for slot in GearSlot.allCases {
            save.slotScrolls[slot.rawValue] = (save.slotScrolls[slot.rawValue] ?? 0) + 100
        }
        // Grant one S-Tier Oracle Spear Epic for immediate build experimentation
        let spear = EquipmentItem(templateId: "eq_oracle_weapon", rarity: .epic)
        save.equipmentInventory.append(spear)
        SoundManager.shared.play(.chestOpen)
        showToast("已发放测试资源包（含 S 级神谕长枪 + 全20章解锁）！")
        persist()
    }

    func unlockAllChaptersForSandbox() {
        save.unlockedChapter = GameCatalog.chapters.count
        SoundManager.shared.play(.levelUp)
        SoundManager.shared.haptic(.medium)
        showToast("已解锁全部 \(GameCatalog.chapters.count) 个章节，可自由挑选体验！")
        persist()
    }

    // MARK: - Quick Hunt (游猎扫荡)

    func performQuickHunt() -> [GachaRewardItem] {
        guard save.energy >= 5 else {
            showToast("体力不足（游猎需消耗 5 点体力）")
            return []
        }
        save.energy -= 5
        let ch = GameCatalog.chapter(for: max(1, save.highestClearedChapter))
        let greedMult = 1.0 + Double(save.talentCardStars["tl_greed"] ?? 0) * 0.10
        let goldGain = Int(Double(ch.goldReward) * 0.75 * greedMult)
        save.gold += goldGain

        var rewards: [GachaRewardItem] = [
            GachaRewardItem(title: "+\(goldGain) 金币", subtitle: "游猎挂机收益", rarity: .rare, iconName: "bitcoinsign.circle.fill", isSTier: false)
        ]

        // Random scrolls
        for _ in 0..<2 {
            let slot = GearSlot.allCases.randomElement()!
            let amount = 6 + ch.id * 2
            save.slotScrolls[slot.rawValue] = (save.slotScrolls[slot.rawValue] ?? 0) + amount
            rewards.append(GachaRewardItem(title: "\(slot.displayName)卷轴 x\(amount)", subtitle: "共享部位升级材料", rarity: .fine, iconName: "scroll.fill", isSTier: false))
        }

        // Gear drop
        let normalPool = GameCatalog.equipmentTemplates.filter { !$0.setType.isSTier }
        let gearTpl = normalPool.randomElement()!
        let gearRarity: ItemRarity = Double.random(in: 0...1) < 0.35 ? .fine : .normal
        save.equipmentInventory.append(EquipmentItem(templateId: gearTpl.id, rarity: gearRarity))
        rewards.append(GachaRewardItem(title: gearTpl.name, subtitle: "游猎装备掉落", rarity: gearRarity, iconName: gearTpl.slot.iconName, isSTier: false))

        // Rune drop
        let runeTpl = GameCatalog.runeTemplates.filter { $0.category == .enhancement || $0.category == .ability }.randomElement()!
        let runeRarity: ItemRarity = Double.random(in: 0...1) < 0.25 ? .rare : .fine
        save.runeInventory.append(RuneItem(templateId: runeTpl.id, rarity: runeRarity))
        rewards.append(GachaRewardItem(title: runeTpl.name, subtitle: "游猎符文掉落", rarity: runeRarity, iconName: runeTpl.iconName, isSTier: false))

        SoundManager.shared.play(.chestOpen)
        persist()
        return rewards
    }

    // MARK: - Battle Entry & Reward Settlement

    func canStartBattle(mode: GameMode) -> Bool {
        refreshEnergy()
        switch mode {
        case .campaign:
            if save.energy < 5 {
                showToast("体力不足（需要 5 点体力，可在顶部免费恢复）")
                return false
            }
            save.energy -= 5
        case .skyTower:
            if save.towerTickets < 1 {
                showToast("今日通天塔门票已用完")
                return false
            }
            save.towerTickets -= 1
        case .pvpArena:
            if save.arenaTickets < 1 {
                showToast("今日竞技场门票已用完")
                return false
            }
            save.arenaTickets -= 1
        case .sealBattle:
            if save.sealAttemptsLeft < 1 {
                showToast("今日封印之战次数已用完")
                return false
            }
            save.sealAttemptsLeft -= 1
        case .goldCave:
            if save.goldCaveAttemptsLeft < 1 {
                showToast("今日金币洞窟次数已用完")
                return false
            }
            save.goldCaveAttemptsLeft -= 1
        }
        persist()
        return true
    }

    func settleBattle(
        mode: GameMode,
        chapter: ChapterDefinition,
        victory: Bool,
        wavesCleared: Int,
        totalWaves: Int,
        kills: Int,
        totalDamageDealt: Int,
        durationSeconds: Int,
        goldPickedUp: Int
    ) -> BattleResultSummary {
        let greedMult = 1.0 + Double(save.talentCardStars["tl_greed"] ?? 0) * 0.10
        let progressRatio = max(0.15, min(1.0, Double(max(1, wavesCleared)) / Double(max(1, totalWaves))))

        var rewardGold = Int(Double(goldPickedUp + Int(Double(chapter.goldReward) * progressRatio)) * greedMult)
        var rewardGems = victory ? chapter.gemReward : Int(Double(chapter.gemReward) * progressRatio * 0.25)
        var rewardScrolls: [GearSlot: Int] = [:]
        var droppedGear: [EquipmentItem] = []
        var droppedRunes: [RuneItem] = []
        var newTowerFloor: Int? = nil
        var arenaDelta: Int? = nil
        var sealNewRecord = false

        switch mode {
        case .campaign:
            if victory {
                if chapter.id > save.highestClearedChapter {
                    save.highestClearedChapter = chapter.id
                    save.unlockedChapter = min(GameCatalog.chapters.count, chapter.id + 1)
                    save.selectedChapter = save.unlockedChapter
                    rewardGems += 120
                }
            }
            // Drops
            let dropCount = victory ? 2 : (wavesCleared >= 5 ? 1 : 0)
            let normalPool = GameCatalog.equipmentTemplates.filter { !$0.setType.isSTier }
            for _ in 0..<dropCount {
                let tpl = normalPool.randomElement()!
                let r: ItemRarity = Double.random(in: 0...1) < 0.30 ? .rare : .fine
                let item = EquipmentItem(templateId: tpl.id, rarity: r)
                save.equipmentInventory.append(item)
                droppedGear.append(item)
            }
            if wavesCleared >= 8 || victory {
                let rTpl = GameCatalog.runeTemplates.filter { $0.category == .enhancement || $0.category == .ability }.randomElement()!
                let r = RuneItem(templateId: rTpl.id, rarity: victory ? .rare : .fine)
                save.runeInventory.append(r)
                droppedRunes.append(r)
            }

        case .skyTower:
            rewardGold = Int(Double(2800 + save.skyTowerFloor * 420) * progressRatio * greedMult)
            rewardGems = victory ? (140 + save.skyTowerFloor * 8) : 30
            if victory {
                save.skyTowerFloor += 5
                save.runeShovels += 2
                save.towerTickets += 1 // Archero 2: clearing a 5-floor tier refunds ticket!
                newTowerFloor = save.skyTowerFloor
            }
            incrementTask("dt_mode", by: 1)

        case .pvpArena:
            let delta = victory ? 28 : -10
            save.arenaRating = max(800, save.arenaRating + delta)
            if victory { save.arenaWins += 1 }
            arenaDelta = delta
            rewardGold = victory ? 4500 : 1800
            rewardGems = victory ? 120 : 40
            incrementTask("dt_mode", by: 1)

        case .sealBattle:
            let damageTier = max(1, totalDamageDealt / 12000)
            rewardGold = 3500 + min(20000, damageTier * 900)
            rewardGems = 80 + min(300, damageTier * 15)
            save.wishCoins += 1
            if totalDamageDealt > save.sealBestDamage {
                save.sealBestDamage = totalDamageDealt
                sealNewRecord = true
            }
            incrementTask("dt_mode", by: 1)

        case .goldCave:
            rewardGold = Int(Double(6000 + wavesCleared * 1250 + goldPickedUp * 3) * greedMult)
            rewardGems = victory ? 90 : 25
            save.goldCaveBestWave = max(save.goldCaveBestWave, wavesCleared)
            incrementTask("dt_mode", by: 1)
        }

        // Scroll rewards
        for slot in GearSlot.allCases.shuffled().prefix(3) {
            let amt = max(2, Int(Double(4 + chapter.id * 2) * progressRatio))
            rewardScrolls[slot] = amt
            save.slotScrolls[slot.rawValue] = (save.slotScrolls[slot.rawValue] ?? 0) + amt
        }

        save.gold += rewardGold
        save.gems += rewardGems
        save.totalKills += kills
        save.totalBattles += 1
        save.playerExp += max(20, kills * 4 + wavesCleared * 12)
        while save.playerExp >= save.playerLevel * 200 {
            save.playerExp -= save.playerLevel * 200
            save.playerLevel += 1
        }

        incrementTask("dt_battle", by: 1)
        incrementTask("dt_kills", by: kills)
        persist()

        return BattleResultSummary(
            mode: mode,
            victory: victory,
            wavesCleared: wavesCleared,
            totalWaves: totalWaves,
            kills: kills,
            totalDamageDealt: totalDamageDealt,
            durationSeconds: durationSeconds,
            rewardGold: rewardGold,
            rewardGems: rewardGems,
            rewardScrolls: rewardScrolls,
            droppedGear: droppedGear,
            droppedRunes: droppedRunes,
            newTowerFloor: newTowerFloor,
            arenaRatingDelta: arenaDelta,
            sealNewRecord: sealNewRecord
        )
    }

    // MARK: - Daily Tasks

    func incrementTask(_ taskId: String, by amount: Int) {
        if let idx = save.dailyTasks.firstIndex(where: { $0.id == taskId }) {
            save.dailyTasks[idx].currentCount = min(save.dailyTasks[idx].targetCount, save.dailyTasks[idx].currentCount + amount)
        }
    }

    func claimTask(_ task: DailyTaskItem) {
        guard let idx = save.dailyTasks.firstIndex(where: { $0.id == task.id }),
              !save.dailyTasks[idx].claimed,
              save.dailyTasks[idx].currentCount >= save.dailyTasks[idx].targetCount else { return }
        save.dailyTasks[idx].claimed = true
        save.gold += task.rewardGold
        save.gems += task.rewardGems
        SoundManager.shared.play(.coin)
        showToast("领取任务奖励：\(task.rewardGold) 金币 + \(task.rewardGems) 钻石")
        persist()
    }

    var unclaimedTaskCount: Int {
        save.dailyTasks.filter { !$0.claimed && $0.currentCount >= $0.targetCount }.count
    }
}
