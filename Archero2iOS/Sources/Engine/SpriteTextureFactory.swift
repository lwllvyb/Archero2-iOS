import SpriteKit
import UIKit

final class SpriteTextureFactory {
    static let shared = SpriteTextureFactory()
    private var cache: [String: SKTexture] = [:]

    private init() {}

    func texture(key: String, size: CGSize, draw: (CGContext, CGRect) -> Void) -> SKTexture {
        if let existing = cache[key] { return existing }
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: size)
            draw(ctx.cgContext, rect)
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        cache[key] = tex
        return tex
    }

    // MARK: - Hero Texture

    func heroTexture(primaryHex: String, secondaryHex: String, weapon: WeaponArchetype) -> SKTexture {
        let key = "hero_\(primaryHex)_\(secondaryHex)_\(weapon.rawValue)"
        let size = CGSize(width: 64, height: 64)
        return texture(key: key, size: size) { ctx, rect in
            let primary = UIColor(hexString: primaryHex)
            let secondary = UIColor(hexString: secondaryHex)

            // Ground shadow
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.35).cgColor)
            ctx.fillEllipse(in: CGRect(x: 12, y: 46, width: 40, height: 14))

            // Cloak / shoulders
            ctx.setFillColor(secondary.cgColor)
            ctx.fillEllipse(in: CGRect(x: 13, y: 20, width: 38, height: 34))

            // Armor chest highlight
            ctx.setFillColor(primary.cgColor)
            ctx.fillEllipse(in: CGRect(x: 18, y: 22, width: 28, height: 24))

            // Head / helmet
            ctx.setFillColor(UIColor(red: 0.98, green: 0.87, blue: 0.76, alpha: 1).cgColor)
            ctx.fillEllipse(in: CGRect(x: 20, y: 10, width: 24, height: 22))

            // Hood / crown trim
            ctx.setFillColor(primary.cgColor)
            let hood = UIBezierPath()
            hood.move(to: CGPoint(x: 18, y: 20))
            hood.addQuadCurve(to: CGPoint(x: 46, y: 20), controlPoint: CGPoint(x: 32, y: 2))
            hood.close()
            ctx.addPath(hood.cgPath)
            ctx.fillPath()

            // Glowing eyes (facing +Y / up in UIKit top-down, rotated dynamically in SK)
            ctx.setFillColor(UIColor.white.cgColor)
            ctx.fillEllipse(in: CGRect(x: 24, y: 18, width: 5, height: 5))
            ctx.fillEllipse(in: CGRect(x: 35, y: 18, width: 5, height: 5))

            // Weapon silhouette on right side
            ctx.setStrokeColor(UIColor(red: 1, green: 0.9, blue: 0.45, alpha: 1).cgColor)
            ctx.setLineWidth(3.5)
            switch weapon {
            case .beamStaff:
                ctx.move(to: CGPoint(x: 49, y: 46))
                ctx.addLine(to: CGPoint(x: 49, y: 8))
                ctx.strokePath()
                ctx.setFillColor(UIColor.cyan.cgColor)
                ctx.fillEllipse(in: CGRect(x: 43, y: 3, width: 12, height: 12))
            case .crossbow:
                ctx.move(to: CGPoint(x: 48, y: 34))
                ctx.addLine(to: CGPoint(x: 48, y: 10))
                ctx.strokePath()
                let bow = UIBezierPath()
                bow.move(to: CGPoint(x: 38, y: 16))
                bow.addQuadCurve(to: CGPoint(x: 58, y: 16), controlPoint: CGPoint(x: 48, y: 6))
                ctx.addPath(bow.cgPath)
                ctx.strokePath()
            case .claws:
                ctx.setStrokeColor(UIColor(red: 1, green: 0.78, blue: 0.25, alpha: 1).cgColor)
                for offset in [-4.0, 0.0, 4.0] {
                    ctx.move(to: CGPoint(x: 48 + offset, y: 28))
                    ctx.addLine(to: CGPoint(x: 52 + offset, y: 10))
                }
                ctx.strokePath()
            }
        }
    }

    // MARK: - Enemy & Boss Textures

    func enemyTexture(archetype: EnemyArchetype) -> SKTexture {
        let isBoss = archetype.isBoss
        let dim: CGFloat = isBoss ? 104 : 52
        return texture(key: "enemy_\(archetype.rawValue)", size: CGSize(width: dim, height: dim)) { ctx, rect in
            let w = rect.width
            let h = rect.height

            // Shadow
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.36).cgColor)
            ctx.fillEllipse(in: CGRect(x: w * 0.16, y: h * 0.72, width: w * 0.68, height: h * 0.22))

            switch archetype {
            case .slimeRusher:
                ctx.setFillColor(UIColor(red: 0.25, green: 0.85, blue: 0.42, alpha: 1).cgColor)
                ctx.fillEllipse(in: CGRect(x: 8, y: 12, width: w - 16, height: h - 20))
                ctx.setFillColor(UIColor(red: 0.55, green: 0.98, blue: 0.66, alpha: 0.7).cgColor)
                ctx.fillEllipse(in: CGRect(x: 14, y: 16, width: 12, height: 9))
                drawAngryEyes(ctx: ctx, y: 24, centerX: w / 2, spread: 7, size: 5, color: .black)

            case .skeletonArcher:
                ctx.setFillColor(UIColor(red: 0.88, green: 0.86, blue: 0.82, alpha: 1).cgColor)
                ctx.fillEllipse(in: CGRect(x: 12, y: 8, width: w - 24, height: h - 20))
                ctx.setStrokeColor(UIColor(red: 0.55, green: 0.35, blue: 0.2, alpha: 1).cgColor)
                ctx.setLineWidth(3)
                ctx.strokeEllipse(in: CGRect(x: 34, y: 10, width: 12, height: 28))
                drawAngryEyes(ctx: ctx, y: 20, centerX: w / 2, spread: 6, size: 5, color: .red)

            case .batSwarm:
                ctx.setFillColor(UIColor(red: 0.48, green: 0.22, blue: 0.68, alpha: 1).cgColor)
                let wing = UIBezierPath()
                wing.move(to: CGPoint(x: w * 0.5, y: h * 0.45))
                wing.addLine(to: CGPoint(x: 4, y: h * 0.22))
                wing.addLine(to: CGPoint(x: 10, y: h * 0.66))
                wing.addLine(to: CGPoint(x: w * 0.5, y: h * 0.56))
                wing.addLine(to: CGPoint(x: w - 10, y: h * 0.66))
                wing.addLine(to: CGPoint(x: w - 4, y: h * 0.22))
                wing.close()
                ctx.addPath(wing.cgPath)
                ctx.fillPath()
                ctx.fillEllipse(in: CGRect(x: w * 0.32, y: h * 0.28, width: w * 0.36, height: h * 0.36))
                drawAngryEyes(ctx: ctx, y: h * 0.42, centerX: w / 2, spread: 5, size: 4, color: .yellow)

            case .fireMage:
                ctx.setFillColor(UIColor(red: 0.88, green: 0.28, blue: 0.14, alpha: 1).cgColor)
                let robe = UIBezierPath()
                robe.move(to: CGPoint(x: w / 2, y: 6))
                robe.addLine(to: CGPoint(x: w - 8, y: h - 10))
                robe.addLine(to: CGPoint(x: 8, y: h - 10))
                robe.close()
                ctx.addPath(robe.cgPath)
                ctx.fillPath()
                ctx.setFillColor(UIColor.orange.cgColor)
                ctx.fillEllipse(in: CGRect(x: w * 0.3, y: 12, width: w * 0.4, height: w * 0.36))
                drawAngryEyes(ctx: ctx, y: 22, centerX: w / 2, spread: 6, size: 4.5, color: .yellow)

            case .stoneGolem:
                ctx.setFillColor(UIColor(red: 0.46, green: 0.50, blue: 0.56, alpha: 1).cgColor)
                let box = UIBezierPath(roundedRect: CGRect(x: 7, y: 8, width: w - 14, height: h - 16), cornerRadius: 10)
                ctx.addPath(box.cgPath)
                ctx.fillPath()
                ctx.setStrokeColor(UIColor(red: 0.96, green: 0.65, blue: 0.18, alpha: 1).cgColor)
                ctx.setLineWidth(2.5)
                ctx.addPath(box.cgPath)
                ctx.strokePath()
                drawAngryEyes(ctx: ctx, y: 22, centerX: w / 2, spread: 8, size: 5, color: .orange)

            case .turretPlant:
                ctx.setFillColor(UIColor(red: 0.16, green: 0.68, blue: 0.48, alpha: 1).cgColor)
                ctx.fillEllipse(in: CGRect(x: 8, y: 8, width: w - 16, height: h - 16))
                ctx.setFillColor(UIColor(red: 0.95, green: 0.25, blue: 0.55, alpha: 1).cgColor)
                ctx.fillEllipse(in: CGRect(x: 15, y: 15, width: w - 30, height: h - 30))
                ctx.setFillColor(UIColor.yellow.cgColor)
                ctx.fillEllipse(in: CGRect(x: 21, y: 21, width: w - 42, height: h - 42))

            case .bomberImp:
                ctx.setFillColor(UIColor(red: 0.95, green: 0.22, blue: 0.26, alpha: 1).cgColor)
                ctx.fillEllipse(in: CGRect(x: 10, y: 14, width: w - 20, height: h - 22))
                ctx.setFillColor(UIColor.yellow.cgColor)
                ctx.fillEllipse(in: CGRect(x: w / 2 - 4, y: 5, width: 8, height: 8))
                drawAngryEyes(ctx: ctx, y: 26, centerX: w / 2, spread: 6, size: 5, color: .white)

            case .bossTroll, .bossNecromancer, .bossInferno, .bossFrostWyrm, .bossVoidAngel,
                 .bossHydra, .bossStormTitan, .bossCrimsonLord:
                let bodyColor: UIColor
                let trimColor: UIColor
                switch archetype {
                case .bossTroll:
                    bodyColor = UIColor(red: 0.22, green: 0.58, blue: 0.34, alpha: 1)
                    trimColor = UIColor(red: 0.95, green: 0.78, blue: 0.26, alpha: 1)
                case .bossNecromancer:
                    bodyColor = UIColor(red: 0.42, green: 0.18, blue: 0.68, alpha: 1)
                    trimColor = UIColor(red: 0.32, green: 0.95, blue: 0.72, alpha: 1)
                case .bossInferno:
                    bodyColor = UIColor(red: 0.85, green: 0.20, blue: 0.12, alpha: 1)
                    trimColor = UIColor(red: 1.0, green: 0.72, blue: 0.14, alpha: 1)
                case .bossFrostWyrm:
                    bodyColor = UIColor(red: 0.16, green: 0.52, blue: 0.86, alpha: 1)
                    trimColor = UIColor(red: 0.68, green: 0.96, blue: 1.0, alpha: 1)
                case .bossHydra:
                    bodyColor = UIColor(red: 0.06, green: 0.46, blue: 0.58, alpha: 1)
                    trimColor = UIColor(red: 0.35, green: 0.95, blue: 0.84, alpha: 1)
                case .bossStormTitan:
                    bodyColor = UIColor(red: 0.20, green: 0.26, blue: 0.64, alpha: 1)
                    trimColor = UIColor(red: 0.98, green: 0.86, blue: 0.28, alpha: 1)
                case .bossCrimsonLord:
                    bodyColor = UIColor(red: 0.62, green: 0.08, blue: 0.20, alpha: 1)
                    trimColor = UIColor(red: 1.0, green: 0.42, blue: 0.56, alpha: 1)
                default:
                    bodyColor = UIColor(red: 0.24, green: 0.14, blue: 0.38, alpha: 1)
                    trimColor = UIColor(red: 1.0, green: 0.32, blue: 0.68, alpha: 1)
                }

                // Boss outer aura ring
                ctx.setStrokeColor(trimColor.withAlphaComponent(0.75).cgColor)
                ctx.setLineWidth(4)
                ctx.strokeEllipse(in: CGRect(x: 8, y: 10, width: w - 16, height: h - 22))

                // Boss main torso
                ctx.setFillColor(bodyColor.cgColor)
                ctx.fillEllipse(in: CGRect(x: 16, y: 18, width: w - 32, height: h - 34))

                // Crown / horns
                ctx.setFillColor(trimColor.cgColor)
                let horns = UIBezierPath()
                horns.move(to: CGPoint(x: 24, y: 24))
                horns.addLine(to: CGPoint(x: 12, y: 4))
                horns.addLine(to: CGPoint(x: 38, y: 16))
                horns.addLine(to: CGPoint(x: w / 2, y: 4))
                horns.addLine(to: CGPoint(x: w - 38, y: 16))
                horns.addLine(to: CGPoint(x: w - 12, y: 4))
                horns.addLine(to: CGPoint(x: w - 24, y: 24))
                horns.close()
                ctx.addPath(horns.cgPath)
                ctx.fillPath()

                drawAngryEyes(ctx: ctx, y: h * 0.44, centerX: w / 2, spread: 14, size: 10, color: trimColor)
            }
        }
    }

    private func drawAngryEyes(ctx: CGContext, y: CGFloat, centerX: CGFloat, spread: CGFloat, size: CGFloat, color: UIColor) {
        ctx.setFillColor(color.cgColor)
        ctx.fillEllipse(in: CGRect(x: centerX - spread - size / 2, y: y - size / 2, width: size, height: size))
        ctx.fillEllipse(in: CGRect(x: centerX + spread - size / 2, y: y - size / 2, width: size, height: size))
    }

    // MARK: - Projectile & Orb Textures

    func projectileTexture(style: String, color: UIColor, size: CGSize) -> SKTexture {
        let key = "proj_\(style)_\(color.description)_\(Int(size.width))x\(Int(size.height))"
        return texture(key: key, size: size) { ctx, rect in
            let w = rect.width
            let h = rect.height
            switch style {
            case "beam":
                ctx.setFillColor(color.withAlphaComponent(0.35).cgColor)
                let outer = UIBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), cornerRadius: w / 2)
                ctx.addPath(outer.cgPath)
                ctx.fillPath()
                ctx.setFillColor(UIColor.white.cgColor)
                let inner = UIBezierPath(roundedRect: rect.insetBy(dx: w * 0.28, dy: 3), cornerRadius: w * 0.22)
                ctx.addPath(inner.cgPath)
                ctx.fillPath()

            case "ring":
                ctx.setStrokeColor(color.cgColor)
                ctx.setLineWidth(5)
                ctx.strokeEllipse(in: rect.insetBy(dx: 4, dy: 4))
                ctx.setStrokeColor(UIColor.white.cgColor)
                ctx.setLineWidth(2)
                ctx.strokeEllipse(in: rect.insetBy(dx: 7, dy: 7))

            case "claw":
                let crescent = UIBezierPath()
                crescent.move(to: CGPoint(x: 2, y: h * 0.7))
                crescent.addQuadCurve(to: CGPoint(x: w - 2, y: h * 0.7), controlPoint: CGPoint(x: w / 2, y: 2))
                crescent.addQuadCurve(to: CGPoint(x: 2, y: h * 0.7), controlPoint: CGPoint(x: w / 2, y: h * 0.45))
                crescent.close()
                ctx.setFillColor(color.cgColor)
                ctx.addPath(crescent.cgPath)
                ctx.fillPath()

            case "sword":
                let blade = UIBezierPath()
                blade.move(to: CGPoint(x: w / 2, y: 1))
                blade.addLine(to: CGPoint(x: w * 0.78, y: h * 0.35))
                blade.addLine(to: CGPoint(x: w * 0.62, y: h * 0.85))
                blade.addLine(to: CGPoint(x: w * 0.38, y: h * 0.85))
                blade.addLine(to: CGPoint(x: w * 0.22, y: h * 0.35))
                blade.close()
                ctx.setFillColor(color.cgColor)
                ctx.addPath(blade.cgPath)
                ctx.fillPath()
                ctx.setFillColor(UIColor.white.cgColor)
                ctx.fill(CGRect(x: w * 0.45, y: 4, width: w * 0.1, height: h * 0.65))

            case "orb":
                ctx.setFillColor(color.withAlphaComponent(0.35).cgColor)
                ctx.fillEllipse(in: rect)
                ctx.setFillColor(color.cgColor)
                ctx.fillEllipse(in: rect.insetBy(dx: 3, dy: 3))
                ctx.setFillColor(UIColor.white.cgColor)
                ctx.fillEllipse(in: rect.insetBy(dx: w * 0.32, dy: h * 0.32))

            default: // arrow / bolt
                let arrow = UIBezierPath()
                arrow.move(to: CGPoint(x: w / 2, y: 1))
                arrow.addLine(to: CGPoint(x: w - 2, y: h * 0.42))
                arrow.addLine(to: CGPoint(x: w * 0.66, y: h * 0.42))
                arrow.addLine(to: CGPoint(x: w * 0.66, y: h - 2))
                arrow.addLine(to: CGPoint(x: w * 0.34, y: h - 2))
                arrow.addLine(to: CGPoint(x: w * 0.34, y: h * 0.42))
                arrow.addLine(to: CGPoint(x: 2, y: h * 0.42))
                arrow.close()
                ctx.setFillColor(color.cgColor)
                ctx.addPath(arrow.cgPath)
                ctx.fillPath()
                ctx.setFillColor(UIColor.white.withAlphaComponent(0.75).cgColor)
                ctx.fill(CGRect(x: w * 0.44, y: 5, width: w * 0.12, height: h * 0.68))
            }
        }
    }

    func dropTexture(kind: String) -> SKTexture {
        let size = CGSize(width: 24, height: 24)
        return texture(key: "drop_\(kind)", size: size) { ctx, rect in
            switch kind {
            case "exp":
                let diamond = UIBezierPath()
                diamond.move(to: CGPoint(x: 12, y: 2))
                diamond.addLine(to: CGPoint(x: 21, y: 12))
                diamond.addLine(to: CGPoint(x: 12, y: 22))
                diamond.addLine(to: CGPoint(x: 3, y: 12))
                diamond.close()
                ctx.setFillColor(UIColor(red: 0.25, green: 0.88, blue: 1.0, alpha: 1).cgColor)
                ctx.addPath(diamond.cgPath)
                ctx.fillPath()

            case "gold":
                ctx.setFillColor(UIColor(red: 1.0, green: 0.80, blue: 0.15, alpha: 1).cgColor)
                ctx.fillEllipse(in: rect.insetBy(dx: 3, dy: 3))
                ctx.setStrokeColor(UIColor(red: 0.85, green: 0.55, blue: 0.05, alpha: 1).cgColor)
                ctx.setLineWidth(2)
                ctx.strokeEllipse(in: rect.insetBy(dx: 4, dy: 4))

            case "heart":
                ctx.setFillColor(UIColor(red: 0.98, green: 0.22, blue: 0.34, alpha: 1).cgColor)
                let heart = UIBezierPath()
                heart.move(to: CGPoint(x: 12, y: 21))
                heart.addCurve(to: CGPoint(x: 3, y: 9), controlPoint1: CGPoint(x: 4, y: 15), controlPoint2: CGPoint(x: 3, y: 12))
                heart.addArc(withCenter: CGPoint(x: 7.5, y: 8.5), radius: 4.5, startAngle: .pi, endAngle: 0, clockwise: true)
                heart.addArc(withCenter: CGPoint(x: 16.5, y: 8.5), radius: 4.5, startAngle: .pi, endAngle: 0, clockwise: true)
                heart.addCurve(to: CGPoint(x: 12, y: 21), controlPoint1: CGPoint(x: 21, y: 12), controlPoint2: CGPoint(x: 20, y: 15))
                ctx.addPath(heart.cgPath)
                ctx.fillPath()

            default: // potion
                let color: UIColor = kind == "potion_invincible"
                    ? UIColor(red: 1.0, green: 0.85, blue: 0.20, alpha: 1)
                    : UIColor(red: 0.92, green: 0.32, blue: 0.98, alpha: 1)
                ctx.setFillColor(color.cgColor)
                ctx.fillEllipse(in: CGRect(x: 4, y: 8, width: 16, height: 14))
                ctx.setFillColor(UIColor.white.cgColor)
                ctx.fill(CGRect(x: 9, y: 3, width: 6, height: 6))
            }
        }
    }

    // MARK: - Pooled FX & Atmospheric Textures

    func particleTexture() -> SKTexture {
        let size = CGSize(width: 16, height: 16)
        return texture(key: "fx_soft_particle", size: size) { ctx, rect in
            let colors = [
                UIColor.white.cgColor,
                UIColor.white.withAlphaComponent(0.7).cgColor,
                UIColor.white.withAlphaComponent(0.0).cgColor
            ] as CFArray
            let space = CGColorSpaceCreateDeviceRGB()
            if let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 0.45, 1.0]) {
                let center = CGPoint(x: rect.midX, y: rect.midY)
                ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: rect.width / 2, options: [])
            }
        }
    }

    func sparkTexture() -> SKTexture {
        let size = CGSize(width: 10, height: 22)
        return texture(key: "fx_spark", size: size) { ctx, rect in
            let diamond = UIBezierPath()
            diamond.move(to: CGPoint(x: rect.midX, y: 1))
            diamond.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.midY))
            diamond.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 1))
            diamond.addLine(to: CGPoint(x: 1, y: rect.midY))
            diamond.close()
            ctx.setFillColor(UIColor.white.cgColor)
            ctx.addPath(diamond.cgPath)
            ctx.fillPath()
        }
    }

    func beveledObstacleTexture(size: CGSize, themeHex: String) -> SKTexture {
        stoneObstacleTexture(size: size, themeHex: themeHex)
    }

    func stoneObstacleTexture(size: CGSize, themeHex: String) -> SKTexture {
        let w = max(20, Int(size.width.rounded()))
        let h = max(20, Int(size.height.rounded()))
        let key = "obs_stone_\(w)x\(h)_\(themeHex)"
        let drawSize = CGSize(width: CGFloat(w) + 10, height: CGFloat(h) + 12)
        return texture(key: key, size: drawSize) { ctx, _ in
            let theme = UIColor(hexString: themeHex)
            let bodyRect = CGRect(x: 5, y: 3, width: CGFloat(w), height: CGFloat(h))

            // Ground contact shadow
            let shadowPath = UIBezierPath(ovalIn: CGRect(x: 4, y: CGFloat(h) * 0.65, width: CGFloat(w) + 2, height: CGFloat(h) * 0.42))
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.48).cgColor)
            ctx.addPath(shadowPath.cgPath)
            ctx.fillPath()

            // Sculpted octagonal boulder silhouette
            let r = bodyRect
            let cut: CGFloat = min(r.width, r.height) * 0.22
            let poly = UIBezierPath()
            poly.move(to: CGPoint(x: r.minX + cut, y: r.minY))
            poly.addLine(to: CGPoint(x: r.maxX - cut, y: r.minY))
            poly.addLine(to: CGPoint(x: r.maxX, y: r.minY + cut))
            poly.addLine(to: CGPoint(x: r.maxX, y: r.maxY - cut))
            poly.addLine(to: CGPoint(x: r.maxX - cut, y: r.maxY))
            poly.addLine(to: CGPoint(x: r.minX + cut, y: r.maxY))
            poly.addLine(to: CGPoint(x: r.minX, y: r.maxY - cut))
            poly.addLine(to: CGPoint(x: r.minX, y: r.minY + cut))
            poly.close()

            ctx.setFillColor(UIColor(red: 0.28, green: 0.31, blue: 0.37, alpha: 1).cgColor)
            ctx.addPath(poly.cgPath)
            ctx.fillPath()

            // Lit top facet
            let topFacet = UIBezierPath(roundedRect: r.insetBy(dx: 5, dy: 5).offsetBy(dx: -1, dy: -2), cornerRadius: 7)
            ctx.setFillColor(UIColor(red: 0.44, green: 0.48, blue: 0.56, alpha: 0.85).cgColor)
            ctx.addPath(topFacet.cgPath)
            ctx.fillPath()

            // Carved biome rune crack
            let crack = UIBezierPath()
            crack.move(to: CGPoint(x: r.midX - 6, y: r.midY - 7))
            crack.addLine(to: CGPoint(x: r.midX + 2, y: r.midY - 1))
            crack.addLine(to: CGPoint(x: r.midX - 2, y: r.midY + 6))
            crack.addLine(to: CGPoint(x: r.midX + 7, y: r.midY + 8))
            ctx.setStrokeColor(theme.withAlphaComponent(0.75).cgColor)
            ctx.setLineWidth(2.0)
            ctx.addPath(crack.cgPath)
            ctx.strokePath()

            // Rim outline
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.24).cgColor)
            ctx.setLineWidth(1.6)
            ctx.addPath(poly.cgPath)
            ctx.strokePath()
        }
    }

    func brickWallTexture(size: CGSize, themeHex: String) -> SKTexture {
        let w = max(24, Int(size.width.rounded()))
        let h = max(24, Int(size.height.rounded()))
        let key = "obs_wall_\(w)x\(h)_\(themeHex)"
        let drawSize = CGSize(width: CGFloat(w) + 8, height: CGFloat(h) + 12)
        return texture(key: key, size: drawSize) { ctx, _ in
            let theme = UIColor(hexString: themeHex)
            let body = CGRect(x: 4, y: 3, width: CGFloat(w), height: CGFloat(h))

            // Deep drop shadow
            let shadow = UIBezierPath(roundedRect: body.offsetBy(dx: 0, dy: 6), cornerRadius: 7)
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.50).cgColor)
            ctx.addPath(shadow.cgPath)
            ctx.fillPath()

            // Base masonry block
            let wallPath = UIBezierPath(roundedRect: body, cornerRadius: 7)
            ctx.setFillColor(UIColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1).cgColor)
            ctx.addPath(wallPath.cgPath)
            ctx.fillPath()

            // Clipped tiled brick courses
            ctx.saveGState()
            ctx.addPath(wallPath.cgPath)
            ctx.clip()

            let brickH: CGFloat = 13
            let brickW: CGFloat = 22
            var rowIdx = 0
            var y = body.minY + 2
            while y < body.maxY - 2 {
                let offsetX: CGFloat = (rowIdx % 2 == 0) ? 2 : -8
                var x = body.minX + offsetX
                while x < body.maxX {
                    let bRect = CGRect(x: x + 1, y: y + 1, width: brickW - 2, height: brickH - 2)
                    let tone: CGFloat = (rowIdx % 2 == 0) ? 0.34 : 0.30
                    ctx.setFillColor(UIColor(red: tone, green: tone + 0.02, blue: tone + 0.07, alpha: 1).cgColor)
                    ctx.fill(bRect)
                    ctx.setFillColor(UIColor.white.withAlphaComponent(0.14).cgColor)
                    ctx.fill(CGRect(x: bRect.minX, y: bRect.minY, width: bRect.width, height: 2))
                    x += brickW
                }
                y += brickH
                rowIdx += 1
            }

            // Top parapet highlight & dark lower wall skirt
            ctx.setFillColor(UIColor.white.withAlphaComponent(0.16).cgColor)
            ctx.fill(CGRect(x: body.minX, y: body.minY, width: body.width, height: 4))
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.32).cgColor)
            ctx.fill(CGRect(x: body.minX, y: body.maxY - 6, width: body.width, height: 6))
            ctx.restoreGState()

            // Glowing biome parapet trim
            ctx.setStrokeColor(theme.withAlphaComponent(0.82).cgColor)
            ctx.setLineWidth(2.2)
            ctx.addPath(wallPath.cgPath)
            ctx.strokePath()
        }
    }

    func waterPoolTexture(size: CGSize, flavor: WaterFlavor) -> SKTexture {
        let w = max(24, Int(size.width.rounded()))
        let h = max(24, Int(size.height.rounded()))
        let key = "obs_water_\(w)x\(h)_\(flavor.rawValue)"
        let drawSize = CGSize(width: CGFloat(w), height: CGFloat(h))
        return texture(key: key, size: drawSize) { ctx, rect in
            let outer = UIBezierPath(roundedRect: rect, cornerRadius: 9)
            let inner = UIBezierPath(roundedRect: rect.insetBy(dx: 3.5, dy: 3.5), cornerRadius: 6)

            let deepColor: UIColor
            let brightColor: UIColor
            let rippleColor: UIColor
            switch flavor {
            case .water:
                deepColor = UIColor(red: 0.05, green: 0.28, blue: 0.56, alpha: 0.96)
                brightColor = UIColor(red: 0.14, green: 0.62, blue: 0.92, alpha: 0.92)
                rippleColor = UIColor(red: 0.72, green: 0.95, blue: 1.0, alpha: 0.55)
            case .magma:
                deepColor = UIColor(red: 0.58, green: 0.12, blue: 0.04, alpha: 0.98)
                brightColor = UIColor(red: 0.98, green: 0.45, blue: 0.08, alpha: 0.95)
                rippleColor = UIColor(red: 1.0, green: 0.88, blue: 0.32, alpha: 0.72)
            case .poison:
                deepColor = UIColor(red: 0.10, green: 0.34, blue: 0.14, alpha: 0.96)
                brightColor = UIColor(red: 0.38, green: 0.78, blue: 0.16, alpha: 0.92)
                rippleColor = UIColor(red: 0.82, green: 1.0, blue: 0.48, alpha: 0.58)
            case .ice:
                deepColor = UIColor(red: 0.08, green: 0.38, blue: 0.64, alpha: 0.96)
                brightColor = UIColor(red: 0.42, green: 0.84, blue: 0.98, alpha: 0.92)
                rippleColor = UIColor(red: 0.92, green: 0.99, blue: 1.0, alpha: 0.72)
            }

            // Stone basin rim
            ctx.setFillColor(UIColor(red: 0.18, green: 0.22, blue: 0.28, alpha: 0.95).cgColor)
            ctx.addPath(outer.cgPath)
            ctx.fillPath()

            // Water gradient interior
            ctx.saveGState()
            ctx.addPath(inner.cgPath)
            ctx.clip()
            let space = CGColorSpaceCreateDeviceRGB()
            if let grad = CGGradient(
                colorsSpace: space,
                colors: [deepColor.cgColor, brightColor.cgColor, deepColor.cgColor] as CFArray,
                locations: [0.0, 0.55, 1.0]
            ) {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: rect.minX, y: rect.minY),
                    end: CGPoint(x: rect.maxX, y: rect.maxY),
                    options: []
                )
            }

            // Crisp wave / magma / poison shimmer streaks
            ctx.setStrokeColor(rippleColor.cgColor)
            ctx.setLineWidth(2.0)
            ctx.setLineCap(.round)
            var y = rect.minY + 11
            var shift = false
            while y < rect.maxY - 8 {
                var x = rect.minX + (shift ? 14 : 7)
                while x < rect.maxX - 12 {
                    let wave = UIBezierPath()
                    wave.move(to: CGPoint(x: x, y: y))
                    wave.addQuadCurve(to: CGPoint(x: x + 14, y: y), controlPoint: CGPoint(x: x + 7, y: y - 3.5))
                    ctx.addPath(wave.cgPath)
                    ctx.strokePath()
                    x += 24
                }
                y += 14
                shift.toggle()
            }
            ctx.restoreGState()

            // Recessed shadow border so player instantly reads "unwalkable water, bullets fly over"
            ctx.setStrokeColor(brightColor.withAlphaComponent(0.70).cgColor)
            ctx.setLineWidth(1.6)
            ctx.addPath(inner.cgPath)
            ctx.strokePath()
        }
    }

    func spikeTrapTexture(size: CGSize, active: Bool) -> SKTexture {
        let w = max(20, Int(size.width.rounded()))
        let h = max(20, Int(size.height.rounded()))
        let key = "obs_spike_\(w)x\(h)_\(active ? "on" : "off")"
        return texture(key: key, size: CGSize(width: CGFloat(w), height: CGFloat(h))) { ctx, rect in
            let plate = UIBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerRadius: 6)
            ctx.setFillColor(UIColor(red: 0.16, green: 0.18, blue: 0.22, alpha: 0.94).cgColor)
            ctx.addPath(plate.cgPath)
            ctx.fillPath()
            ctx.setStrokeColor((active ? UIColor(red: 0.98, green: 0.24, blue: 0.30, alpha: 0.92) : UIColor.white.withAlphaComponent(0.22)).cgColor)
            ctx.setLineWidth(active ? 2.2 : 1.4)
            ctx.addPath(plate.cgPath)
            ctx.strokePath()

            let pts: [(CGFloat, CGFloat)] = [
                (0.28, 0.28), (0.72, 0.28),
                (0.50, 0.52),
                (0.28, 0.74), (0.72, 0.74)
            ]
            for (px, py) in pts {
                let cx = rect.width * px
                let cy = rect.height * py
                // Socket hole
                ctx.setFillColor(UIColor.black.withAlphaComponent(0.75).cgColor)
                ctx.fillEllipse(in: CGRect(x: cx - 4.5, y: cy - 3.5, width: 9, height: 7))

                if active {
                    // Raised sharp metallic crimson-tipped spike
                    let spike = UIBezierPath()
                    spike.move(to: CGPoint(x: cx, y: cy - 10))
                    spike.addLine(to: CGPoint(x: cx + 4.5, y: cy + 2))
                    spike.addLine(to: CGPoint(x: cx - 4.5, y: cy + 2))
                    spike.close()
                    ctx.setFillColor(UIColor(red: 0.88, green: 0.92, blue: 0.98, alpha: 1).cgColor)
                    ctx.addPath(spike.cgPath)
                    ctx.fillPath()

                    let tip = UIBezierPath()
                    tip.move(to: CGPoint(x: cx, y: cy - 10))
                    tip.addLine(to: CGPoint(x: cx + 2.2, y: cy - 4))
                    tip.addLine(to: CGPoint(x: cx - 2.2, y: cy - 4))
                    tip.close()
                    ctx.setFillColor(UIColor(red: 1.0, green: 0.22, blue: 0.28, alpha: 1).cgColor)
                    ctx.addPath(tip.cgPath)
                    ctx.fillPath()
                }
            }
        }
    }

    func explosiveBarrelTexture(size: CGSize, damaged: Bool) -> SKTexture {
        let w = max(20, Int(size.width.rounded()))
        let h = max(20, Int(size.height.rounded()))
        let key = "obs_barrel_\(w)x\(h)_\(damaged ? "dmg" : "full")"
        let drawSize = CGSize(width: CGFloat(w) + 8, height: CGFloat(h) + 10)
        return texture(key: key, size: drawSize) { ctx, _ in
            let body = CGRect(x: 4, y: 3, width: CGFloat(w), height: CGFloat(h))

            // Shadow
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.45).cgColor)
            ctx.fillEllipse(in: CGRect(x: 4, y: body.maxY - 6, width: body.width, height: 11))

            // Barrel drum
            let barrelPath = UIBezierPath(roundedRect: body, cornerRadius: body.width * 0.28)
            ctx.setFillColor((damaged ? UIColor(red: 0.94, green: 0.28, blue: 0.14, alpha: 1) : UIColor(red: 0.76, green: 0.18, blue: 0.14, alpha: 1)).cgColor)
            ctx.addPath(barrelPath.cgPath)
            ctx.fillPath()

            // Iron hoops
            ctx.setFillColor(UIColor(red: 0.24, green: 0.26, blue: 0.30, alpha: 1).cgColor)
            ctx.fill(CGRect(x: body.minX + 1, y: body.minY + body.height * 0.22, width: body.width - 2, height: 4.5))
            ctx.fill(CGRect(x: body.minX + 1, y: body.maxY - body.height * 0.28, width: body.width - 2, height: 4.5))

            // Center warning flame emblem
            let flame = UIBezierPath()
            flame.move(to: CGPoint(x: body.midX, y: body.midY - 7))
            flame.addQuadCurve(to: CGPoint(x: body.midX + 6, y: body.midY + 4), controlPoint: CGPoint(x: body.midX + 7, y: body.midY - 2))
            flame.addQuadCurve(to: CGPoint(x: body.midX, y: body.midY + 7), controlPoint: CGPoint(x: body.midX + 3, y: body.midY + 7))
            flame.addQuadCurve(to: CGPoint(x: body.midX - 6, y: body.midY + 4), controlPoint: CGPoint(x: body.midX - 3, y: body.midY + 7))
            flame.addQuadCurve(to: CGPoint(x: body.midX, y: body.midY - 7), controlPoint: CGPoint(x: body.midX - 7, y: body.midY - 2))
            flame.close()
            ctx.setFillColor(UIColor(red: 1.0, green: 0.85, blue: 0.22, alpha: 1).cgColor)
            ctx.addPath(flame.cgPath)
            ctx.fillPath()

            // Glowing rim
            ctx.setStrokeColor((damaged ? UIColor.yellow : UIColor(red: 1.0, green: 0.65, blue: 0.25, alpha: 0.85)).cgColor)
            ctx.setLineWidth(damaged ? 2.4 : 1.6)
            ctx.addPath(barrelPath.cgPath)
            ctx.strokePath()
        }
    }
}

extension UIColor {
    convenience init(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgb: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgb)
        let r = CGFloat((rgb & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((rgb & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(rgb & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
