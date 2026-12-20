import CoreGraphics
import Foundation

// MARK: - Deterministic Seeded PRNG (SplitMix64)

struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextInt(_ upperBound: Int) -> Int {
        guard upperBound > 1 else { return 0 }
        return Int(next() % UInt64(upperBound))
    }

    mutating func nextBool(probability: Double = 0.5) -> Bool {
        let unit = Double(next() >> 11) * (1.0 / Double(1 << 53))
        return unit < probability
    }
}

// MARK: - Procedural Terrain Layout Data

struct TerrainPlacement {
    let kind: ObstacleKind
    let rect: CGRect
    let gridSpanCols: Int
    let gridSpanRows: Int
}

struct GeneratedArenaLayout {
    let archetypeName: String
    let waterFlavor: WaterFlavor
    let placements: [TerrainPlacement]
    let reachableSpawnPoints: [CGPoint]
    let seedUsed: UInt64
}

enum WaterFlavor: String {
    case water   // 碧蓝水域
    case magma   // 炽热熔岩河
    case poison  // 剧毒沼泽水
    case ice     // 冰晶深潭

    static func forChapter(_ chapterId: Int) -> WaterFlavor {
        switch chapterId {
        case 3, 6, 15, 18: return .magma
        case 14, 12: return .poison
        case 4, 8, 17: return .ice
        default: return .water
        }
    }

    var label: String {
        switch self {
        case .water: return "水域"
        case .magma: return "熔岩河"
        case .poison: return "毒沼"
        case .ice: return "冰河"
        }
    }
}

enum TerrainArchetype: String, CaseIterable {
    case riverCrossing
    case fortressBunkers
    case crossMoat
    case zigZagWalls
    case islandSanctuary
    case barrelAmbush
    case spikeGauntlet
    case lShapeCover
    case canyonChoke
    case diagonalBarricade
    case twinPillars
    case scatteredWilds

    var displayName: String {
        switch self {
        case .riverCrossing: return "护城河桥"
        case .fortressBunkers: return "堡垒掩体"
        case .crossMoat: return "十字水渠"
        case .zigZagWalls: return "曲折石墙"
        case .islandSanctuary: return "水域孤岛"
        case .barrelAmbush: return "爆裂阵地"
        case .spikeGauntlet: return "地刺长廊"
        case .lShapeCover: return "错落高墙"
        case .canyonChoke: return "峡谷隘口"
        case .diagonalBarricade: return "斜向战壕"
        case .twinPillars: return "双潭石柱"
        case .scatteredWilds: return "荒野乱石"
        }
    }
}

// MARK: - BFS-Validated Procedural Arena Terrain Generator

enum ArenaTerrainGenerator {
    static let cols = 7
    static let rows = 9

    private struct GridCoord: Hashable {
        let c: Int
        let r: Int
    }

    static func generate(
        arenaRect: CGRect,
        chapterId: Int,
        wave: Int,
        runSeed: UInt64,
        isBossWave: Bool,
        isPvP: Bool = false
    ) -> GeneratedArenaLayout {
        let flavor = WaterFlavor.forChapter(chapterId)
        let baseSeed = mixSeed(runSeed, chapterId: chapterId, wave: wave)

        // Boss rooms & PvP use cleaner flank-only templates so major telegraphs stay readable
        if isBossWave || isPvP {
            var rng = SplitMix64(seed: baseSeed)
            let grid = buildBossGrid(chapterId: chapterId, rng: &rng)
            let reachable = computeReachableCells(grid: grid)
            return materialize(
                grid: grid,
                reachable: reachable,
                arenaRect: arenaRect,
                archetypeName: isPvP ? "竞技石柱阵" : "首领圣坛",
                flavor: flavor,
                seedUsed: baseSeed
            )
        }

        // Try up to 12 deterministic seed derivations until BFS + openness validation passes
        for attempt in 0..<12 {
            let attemptSeed = baseSeed &+ UInt64(attempt) &* 0x517CC1B727220A95
            var rng = SplitMix64(seed: attemptSeed)
            let archetype = pickWeightedArchetype(chapterId: chapterId, wave: wave, rng: &rng)
            var grid = buildArchetypeGrid(archetype, chapterId: chapterId, rng: &rng)

            // Random horizontal mirror for double layout variety
            if rng.nextBool(probability: 0.5) {
                grid = mirrorHorizontally(grid)
            }

            // Enforce clear spawn & portal zones
            clearReservedZones(&grid)

            // BFS reachability & openness invariant check
            let reachable = computeReachableCells(grid: grid)
            let spawnCell = GridCoord(c: 3, r: 0)
            let portalCell = GridCoord(c: 3, r: rows - 1)
            let totalCells = cols * rows
            let minWalkable = Int(Double(totalCells) * 0.54)

            if reachable.contains(spawnCell),
               reachable.contains(portalCell),
               reachable.count >= minWalkable,
               hasUpperEnemySpawnSpace(reachable: reachable) {
                return materialize(
                    grid: grid,
                    reachable: reachable,
                    arenaRect: arenaRect,
                    archetypeName: archetype.displayName,
                    flavor: flavor,
                    seedUsed: attemptSeed
                )
            }
        }

        // Guaranteed valid fallback layout (never soft-locks)
        var fallbackGrid = emptyGrid()
        fallbackGrid[4][1] = .stone
        fallbackGrid[4][5] = .stone
        fallbackGrid[2][2] = .water
        fallbackGrid[2][4] = .water
        fallbackGrid[6][2] = .barrel
        fallbackGrid[6][4] = .barrel
        let reachable = computeReachableCells(grid: fallbackGrid)
        return materialize(
            grid: fallbackGrid,
            reachable: reachable,
            arenaRect: arenaRect,
            archetypeName: TerrainArchetype.twinPillars.displayName,
            flavor: flavor,
            seedUsed: baseSeed
        )
    }

    // MARK: - Seed Mixing & Archetype Selection

    private static func mixSeed(_ runSeed: UInt64, chapterId: Int, wave: Int) -> UInt64 {
        var s = runSeed ^ (UInt64(max(1, chapterId)) &* 0x9E3779B97F4A7C15)
        s ^= (UInt64(max(1, wave)) &* 0xBF58476D1CE4E5B9)
        s = (s ^ (s >> 30)) &* 0x94D049BB133111EB
        return s
    }

    private static func pickWeightedArchetype(
        chapterId: Int,
        wave: Int,
        rng: inout SplitMix64
    ) -> TerrainArchetype {
        // Early wave 1 of Chapter 1 uses lighter, friendly cover so first-time players learn immediately
        if chapterId == 1 && wave == 1 {
            let intro: [TerrainArchetype] = [.twinPillars, .barrelAmbush, .lShapeCover, .riverCrossing]
            return intro[rng.nextInt(intro.count)]
        }

        var pool: [TerrainArchetype] = TerrainArchetype.allCases
        // Biome weights make each chapter feel distinct while keeping full randomness
        switch chapterId {
        case 4, 8, 11, 14, 17: // Water / Ice / Swamp chapters favor water moats & islands
            pool += [.riverCrossing, .crossMoat, .islandSanctuary, .twinPillars]
        case 2, 12, 15, 18: // Crypt / Bamboo / Castle chapters favor walls & spikes
            pool += [.fortressBunkers, .zigZagWalls, .spikeGauntlet, .lShapeCover]
        case 3, 6, 13, 16: // Volcano / Storm / Vault chapters favor barrels, lava moats & chokes
            pool += [.barrelAmbush, .riverCrossing, .canyonChoke, .spikeGauntlet]
        default:
            pool += [.scatteredWilds, .fortressBunkers, .riverCrossing, .barrelAmbush]
        }
        return pool[rng.nextInt(pool.count)]
    }

    // MARK: - Archetype Grid Builders

    private static func emptyGrid() -> [[ObstacleKind?]] {
        Array(repeating: Array(repeating: nil, count: cols), count: rows)
    }

    private static func buildBossGrid(chapterId: Int, rng: inout SplitMix64) -> [[ObstacleKind?]] {
        var g = emptyGrid()
        let style = rng.nextInt(3)
        switch style {
        case 0:
            g[2][1] = .stone; g[2][5] = .stone
            g[6][1] = .barrel; g[6][5] = .barrel
        case 1:
            g[3][0] = .water; g[4][0] = .water
            g[3][6] = .water; g[4][6] = .water
            g[2][2] = .barrel; g[2][4] = .barrel
        default:
            g[2][1] = .wall; g[2][5] = .wall
            g[5][1] = .stone; g[5][5] = .stone
        }
        clearReservedZones(&g)
        return g
    }

    private static func buildArchetypeGrid(
        _ archetype: TerrainArchetype,
        chapterId: Int,
        rng: inout SplitMix64
    ) -> [[ObstacleKind?]] {
        var g = emptyGrid()
        let addExtraBarrel = rng.nextBool(probability: 0.72)
        let addExtraSpikes = chapterId >= 2 && rng.nextBool(probability: 0.45)

        switch archetype {
        case .riverCrossing:
            // Horizontal water moat across middle with 2 walkable stone bridges
            let riverRow = rng.nextBool() ? 4 : 5
            let bridge1 = 1 + rng.nextInt(2)     // col 1 or 2
            let bridge2 = 4 + rng.nextInt(2)     // col 4 or 5
            for c in 0..<cols where c != bridge1 && c != bridge2 {
                g[riverRow][c] = .water
            }
            // Flanking cover boulders & barrels so player can snipe across water
            g[riverRow - 2][rng.nextBool() ? 1 : 2] = .stone
            g[riverRow - 2][rng.nextBool() ? 4 : 5] = .stone
            if addExtraBarrel {
                g[riverRow + 1][3] = .barrel
            }

        case .fortressBunkers:
            // Twin brick L-bunkers protecting left & right sides
            g[3][1] = .wall; g[3][2] = .wall; g[4][1] = .wall
            g[5][4] = .wall; g[5][5] = .wall; g[4][5] = .wall
            g[6][1] = rng.nextBool() ? .barrel : .stone
            g[2][5] = rng.nextBool() ? .barrel : .stone
            if addExtraSpikes {
                g[4][3] = .spikes
            }

        case .crossMoat:
            // 4 corner water ponds with central stone cover & cross highway
            let ponds: [(Int, Int)] = [(2, 1), (2, 2), (2, 4), (2, 5), (6, 1), (6, 2), (6, 4), (6, 5)]
            for (r, c) in ponds {
                if rng.nextBool(probability: 0.85) {
                    g[r][c] = .water
                }
            }
            g[4][1] = .stone
            g[4][5] = .stone
            if addExtraBarrel {
                g[4][3] = .barrel
            }

        case .zigZagWalls:
            // Alternating horizontal brick walls forcing tactical kiting
            for c in 0...3 { g[3][c] = .wall }
            for c in 3...6 { g[5][c] = .wall }
            g[2][5] = .barrel
            g[6][1] = .barrel
            if addExtraSpikes {
                g[4][2] = .spikes
                g[4][4] = .spikes
            }

        case .islandSanctuary:
            // Outer water canals leaving a central combat island + side bridges
            for r in 2...6 {
                if r != 4 {
                    g[r][1] = .water
                    g[r][5] = .water
                }
            }
            g[3][3] = rng.nextBool() ? .stone : .barrel
            g[5][3] = .stone
            if addExtraSpikes {
                g[4][1] = .spikes
                g[4][5] = .spikes
            }

        case .barrelAmbush:
            // Explosive tactical arena: boulders paired with chain-reaction barrels
            let pairs: [(Int, Int, ObstacleKind)] = [
                (2, 1, .stone), (2, 2, .barrel),
                (3, 4, .barrel), (3, 5, .stone),
                (5, 1, .barrel), (5, 2, .wall),
                (6, 4, .wall), (6, 5, .barrel)
            ]
            for (r, c, k) in pairs where rng.nextBool(probability: 0.85) {
                g[r][c] = k
            }
            if rng.nextBool() {
                g[4][3] = .barrel
            }

        case .spikeGauntlet:
            // Brick corridor walls + alternating timed spike traps in the center
            g[3][1] = .wall; g[4][1] = .wall; g[5][1] = .wall
            g[3][5] = .wall; g[4][5] = .wall; g[5][5] = .wall
            g[3][3] = .spikes; g[4][2] = .spikes; g[4][4] = .spikes; g[5][3] = .spikes
            if addExtraBarrel {
                g[2][3] = .barrel
                g[6][3] = .barrel
            }

        case .lShapeCover:
            // Asymmetrical masonry cover + water corner basin
            g[2][1] = .wall; g[3][1] = .wall; g[3][2] = .wall
            g[5][4] = .wall; g[5][5] = .wall; g[6][5] = .wall
            g[6][1] = .water; g[6][2] = .water
            g[2][5] = .stone
            if addExtraBarrel {
                g[4][3] = .barrel
            }

        case .canyonChoke:
            // Heavy stone flanks narrowing middle + water margins
            g[4][0] = .stone; g[4][1] = .stone
            g[4][5] = .stone; g[4][6] = .stone
            g[3][2] = .barrel; g[5][4] = .barrel
            g[2][1] = .water; g[6][5] = .water
            if addExtraSpikes {
                g[4][3] = .spikes
            }

        case .diagonalBarricade:
            // Diagonal wall/stone line with safe gaps for weaving
            let diag: [(Int, Int)] = [(2, 1), (3, 2), (5, 4), (6, 5)]
            for (r, c) in diag {
                g[r][c] = rng.nextBool(probability: 0.65) ? .wall : .stone
            }
            g[2][5] = .water; g[3][5] = .water
            g[5][1] = .water; g[6][1] = .water
            if addExtraBarrel {
                g[4][3] = .barrel
            }

        case .twinPillars:
            // Symmetrical water pools + heavy stone monoliths + explosive flanks
            g[3][1] = .water; g[3][2] = .water
            g[5][4] = .water; g[5][5] = .water
            g[5][1] = .stone; g[3][5] = .stone
            g[2][4] = .barrel; g[6][2] = .barrel
            if addExtraSpikes {
                g[4][3] = .spikes
            }

        case .scatteredWilds:
            // Organic randomized scatter across rows 2...6
            let targetCount = 7 + rng.nextInt(5)
            var placed = 0
            var guardLoops = 0
            while placed < targetCount && guardLoops < 40 {
                guardLoops += 1
                let r = 2 + rng.nextInt(5) // rows 2..6
                let c = rng.nextInt(cols)
                if g[r][c] != nil { continue }
                let roll = rng.nextInt(100)
                let kind: ObstacleKind
                if roll < 30 { kind = .stone }
                else if roll < 54 { kind = .wall }
                else if roll < 76 { kind = .water }
                else if roll < 90 { kind = .barrel }
                else { kind = .spikes }
                g[r][c] = kind
                placed += 1
            }
        }

        return g
    }

    private static func mirrorHorizontally(_ grid: [[ObstacleKind?]]) -> [[ObstacleKind?]] {
        grid.map { Array($0.reversed()) }
    }

    private static func clearReservedZones(_ grid: inout [[ObstacleKind?]]) {
        // Player spawn zone (bottom-center)
        for r in 0...1 {
            for c in 2...4 {
                grid[r][c] = nil
            }
        }
        // Exit portal zone (top-center)
        for r in (rows - 2)..<rows {
            for c in 2...4 {
                grid[r][c] = nil
            }
        }
    }

    // MARK: - BFS Reachability Validation

    private static func computeReachableCells(grid: [[ObstacleKind?]]) -> Set<GridCoord> {
        let start = GridCoord(c: 3, r: 0)
        var visited: Set<GridCoord> = [start]
        var queue: [GridCoord] = [start]
        var head = 0
        let dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]

        while head < queue.count {
            let cur = queue[head]
            head += 1
            for (dc, dr) in dirs {
                let nc = cur.c + dc
                let nr = cur.r + dr
                guard nc >= 0, nc < cols, nr >= 0, nr < rows else { continue }
                let next = GridCoord(c: nc, r: nr)
                if visited.contains(next) { continue }
                if let kind = grid[nr][nc], kind.blocksGroundMovement {
                    continue
                }
                visited.insert(next)
                queue.append(next)
            }
        }
        return visited
    }

    private static func hasUpperEnemySpawnSpace(reachable: Set<GridCoord>) -> Bool {
        let upperCount = reachable.filter { $0.r >= 4 }.count
        return upperCount >= 8
    }

    // MARK: - Cell Merging & World Coordinate Materialization

    private static func materialize(
        grid: [[ObstacleKind?]],
        reachable: Set<GridCoord>,
        arenaRect: CGRect,
        archetypeName: String,
        flavor: WaterFlavor,
        seedUsed: UInt64
    ) -> GeneratedArenaLayout {
        let marginX: CGFloat = 18
        let marginY: CGFloat = 22
        let usableRect = arenaRect.insetBy(dx: marginX, dy: marginY)
        let cellW = usableRect.width / CGFloat(cols)
        let cellH = usableRect.height / CGFloat(rows)

        var consumed = Array(repeating: Array(repeating: false, count: cols), count: rows)
        var placements: [TerrainPlacement] = []

        for r in 0..<rows {
            for c in 0..<cols {
                guard !consumed[r][c], let kind = grid[r][c] else { continue }

                // Merge contiguous walls and water strips into cohesive elongated structures
                if kind == .wall || kind == .water {
                    var spanC = 1
                    while c + spanC < cols, !consumed[r][c + spanC], grid[r][c + spanC] == kind {
                        spanC += 1
                    }
                    var spanR = 1
                    if spanC == 1 {
                        while r + spanR < rows, !consumed[r + spanR][c], grid[r + spanR][c] == kind {
                            spanR += 1
                        }
                    }
                    for rr in r..<(r + spanR) {
                        for cc in c..<(c + spanC) {
                            consumed[rr][cc] = true
                        }
                    }
                    let inset: CGFloat = kind == .water ? 1.5 : 2.5
                    let rect = CGRect(
                        x: usableRect.minX + CGFloat(c) * cellW + inset,
                        y: usableRect.minY + CGFloat(r) * cellH + inset,
                        width: CGFloat(spanC) * cellW - inset * 2,
                        height: CGFloat(spanR) * cellH - inset * 2
                    )
                    placements.append(TerrainPlacement(kind: kind, rect: rect, gridSpanCols: spanC, gridSpanRows: spanR))
                } else {
                    consumed[r][c] = true
                    let side = min(cellW, cellH) * (kind == .spikes ? 0.88 : (kind == .barrel ? 0.78 : 0.86))
                    let cx = usableRect.minX + (CGFloat(c) + 0.5) * cellW
                    let cy = usableRect.minY + (CGFloat(r) + 0.5) * cellH
                    let rect = CGRect(x: cx - side / 2, y: cy - side / 2, width: side, height: side)
                    placements.append(TerrainPlacement(kind: kind, rect: rect, gridSpanCols: 1, gridSpanRows: 1))
                }
            }
        }

        // Convert reachable non-spike cells in upper/mid arena into guaranteed safe grounded spawn points
        let spawnPoints: [CGPoint] = reachable
            .filter { $0.r >= 3 && grid[$0.r][$0.c] == nil }
            .sorted { ($0.r, $0.c) < ($1.r, $1.c) }
            .map { cell in
                CGPoint(
                    x: usableRect.minX + (CGFloat(cell.c) + 0.5) * cellW,
                    y: usableRect.minY + (CGFloat(cell.r) + 0.5) * cellH
                )
            }

        return GeneratedArenaLayout(
            archetypeName: archetypeName,
            waterFlavor: flavor,
            placements: placements,
            reachableSpawnPoints: spawnPoints,
            seedUsed: seedUsed
        )
    }
}
