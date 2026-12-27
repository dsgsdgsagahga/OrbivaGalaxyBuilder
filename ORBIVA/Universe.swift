import Foundation

typealias Vector = SIMD2<Double>
extension Vector {
    var length: Double { sqrt(x*x + y*y) }
    var perpendicular: Vector { Vector(-y, x) }
}

enum WorldKind: String, Codable, CaseIterable {
    case terra = "Terra", cinder = "Cinder", frost = "Frost", aurelia = "Aurelia"
    case pelagos = "Pelagos", azure = "Azure", shard = "Shard"
    var index: Int { Self.allCases.firstIndex(of: self)! }
    var climate: String { ["Temperate", "Volcanic", "Ice world", "Ringed giant", "Ocean world", "Gas giant", "Crystalline"][index] }
    var size: Double { [21, 14, 16, 23, 19, 24, 18][index] }
    var price: Double { [80, 160, 300, 650, 1250, 2100, 3800][index] }
    var output: Double { [3, 5, 8, 14, 22, 30, 45][index] }
    var habitat: String {
        ["Grow forests along the coasts of a mild, ocean-rich world.",
         "Harness volcanic heat to power underground settlements.",
         "Melt a path through the ice to warm the seas below.",
         "Build floating colonies above bands of golden clouds.",
         "Seed the deep ocean with light-loving microorganisms.",
         "Suspend habitats between layers of blue hydrogen.",
         "Channel starlight through a lattice of living crystals."][index]
    }
}

enum Era: Int, CaseIterable {
    case barren, life, settlement, city, civilization
    var name: String { ["Barren", "First life", "Settlements", "Cities", "Civilization"][rawValue] }
    var action: String { ["Seed life", "Build settlements", "Raise cities", "Unite civilization", "Fully evolved"][rawValue] }
    var population: String { ["0", "Microbes", "24.5K", "8.2M", "2.4B"][rawValue] }
    var icon: String { ["circle.dotted","leaf.fill","house.fill","building.2.fill","globe.americas.fill"][rawValue] }
}

// Orbital elements for a Newtonian two-body orbit. Distances are in simulation units.
struct Orbit: Codable {
    static let lanes: [Double] = [77, 116, 155, 194]
    static let mu = 56_000.0
    var axis: Double
    var eccentricity: Double
    var periDirection: Vector
    var direction: Double
    var mean: Double
    var periapsis: Double { axis * (1 - eccentricity) }
    var apoapsis: Double { axis * (1 + eccentricity) }
    var angularVelocity: Double { direction * sqrt(Self.mu / pow(axis, 3)) }

    static func circle(_ radius: Double, angle: Double = .pi / 2, direction: Double = -1) -> Self {
        Orbit(axis: radius, eccentricity: 0, periDirection: Vector(1,0), direction: direction, mean: angle)
    }

    static func bound(position p: Vector, velocity v: Vector, gravity: Double) -> Self? {
        let gm = mu * gravity
        let inverseAxis = 2 / p.length - (v.x*v.x + v.y*v.y)/gm
        guard inverseAxis > 0 else { return nil }
        let momentum = p.x*v.y - p.y*v.x
        let eccentric = -v.perpendicular * (momentum/gm) - p/p.length
        let e = eccentric.length
        guard e < 1 else { return nil }
        let u = e > 0.00001 ? eccentric/e : p/p.length
        let cosE = (p.x*u.x + p.y*u.y) * inverseAxis + e
        let sinE = (p.y*u.x - p.x*u.y) * inverseAxis / sqrt(1 - e*e)
        return Orbit(axis: 1/inverseAxis, eccentricity: e, periDirection: u,
                     direction: momentum < 0 ? -1 : 1, mean: atan2(sinE,cosE) - e*sinE)
    }

    func point(at anomaly: Double) -> Vector {
        let y = sqrt(1 - eccentricity*eccentricity) * sin(anomaly)
        return (periDirection * (cos(anomaly) - eccentricity) + periDirection.perpendicular * y) * axis
    }
    func position(after time: Double = 0, gravity: Double = 1) -> Vector {
        let m = mean + time * angularVelocity * sqrt(gravity)
        var a = m
        if eccentricity > 1e-6 {
            for _ in 0..<6 { a -= (a - eccentricity * sin(a) - m) / (1 - eccentricity * cos(a)) }
        }
        return point(at: a)
    }
}

struct Launch {
    enum Outcome: Equatable { case orbit, impact, escape }
    var path: [Vector] = []
    var outcome: Outcome
    var orbit: Orbit?
    var power: Double
    var crossing = false

    // A horizontal stroke of 88 points gives circular speed under standard gravity.
    // Forgive small errors in speed and direction, especially on compact screens.
    init(radius: Double, stroke: Vector, gravity: Double, neighbors: [Orbit]) {
        let p = Vector(0, radius)
        var impulse = stroke / 88
        power = min(impulse.length, 2)
        if abs(impulse.y) < 0.12 { impulse.y = 0 }
        if abs(impulse.length / sqrt(gravity) - 1) < 0.095, impulse.length > 0 {
            impulse *= sqrt(gravity) / impulse.length
        }
        if impulse.length > 2 { impulse = impulse / impulse.length * 2 }
        var v = impulse * sqrt(Orbit.mu / radius)
        let bounds = Orbit.bound(position: p, velocity: v, gravity: gravity)
        if let o = bounds, o.periapsis >= 53, o.apoapsis <= 208 {
            orbit = o
            outcome = .orbit
            crossing = neighbors.contains { $0.periapsis < o.apoapsis + 18 && o.periapsis < $0.apoapsis + 18 }
            let period = 2 * Double.pi / abs(o.angularVelocity) / sqrt(gravity)
            path = (0...128).map { o.position(after: period * Double($0) / 128, gravity: gravity) }
        } else {
            // Trace unbound or star-crossing paths to the first physical boundary.
            var q = p
            let dt = 0.12
            path = [q]
            outcome = .escape
            for _ in 0..<1400 {
                v -= q * (dt * Orbit.mu * gravity / pow(q.length, 3))
                q += v * dt
                path.append(q)
                if q.length < 53 { outcome = .impact; break }
                if q.length > 208 { break }
            }
        }
    }
}

struct World: Codable, Identifiable {
    var id = UUID()
    var kind: WorldKind
    var orbit: Orbit
    var stage = 0
    var era: Era { Era(rawValue: stage) ?? .civilization }
    var output: Double { kind.output * pow(2, Double(stage)) }
    var cost: Double { (kind.price + 100) * pow(3, Double(stage)) }
}

struct StarSystem: Codable, Identifiable {
    var id: Int
    var level = 0
    var worlds = [World]()
    var gravity = 1.0
    var shield = false
    var name: String { ["Helios", "Lyra", "Vesper"][id] }
    var galaxy: String { ["Milky Way", "Andromeda", "Triangulum"][id] }
    var stellarClass: String { ["Yellow dwarf", "Blue giant", "Violet giant"][id] }
    var starPrice: Int { [0, 24, 58][id] }
    var multiplier: Double { [1, 2, 4][id] }
    var starPower: Double { level == 0 ? 0 : (2 * pow(1.65, Double(level - 1))).rounded() }
    var total: Double { multiplier * (starPower + worlds.reduce(0) { $0 + $1.output }) }
    var upgradePrice: Double { (120 * pow(2.15, Double(level-1))).rounded() }
    var starRadius: Double { 32 + min(9, Double(level) * 1.5) }
    var nextRadius: Double {
        [116.0, 77, 155, 194].max { a,b in
            func score(_ r: Double) -> Double {
                worlds.map { min(abs(r-$0.orbit.axis),38) }.min() ?? 38
            }
            return score(a) < score(b)
        } ?? 116
    }
    func price(_ kind: WorldKind) -> Double { worlds.isEmpty && kind == .terra ? 0 : kind.price }
    var remaining: [WorldKind] { WorldKind.allCases.filter { k in !worlds.contains { $0.kind == k } } }
}

struct Goal: Identifiable {
    let id: String
    let icon: String
    let name: String
    let detail: String
    let current: Int
    let target: Int
    let reward: Int
    init(_ id: String,_ icon: String,_ name: String,_ detail: String,_ current: Int,_ target: Int,_ reward: Int) {
        self.id = id; self.icon = icon; self.name = name; self.detail = detail
        self.current = min(target,current); self.target = target; self.reward = reward
    }
}

struct Universe: Codable {
    var systems = [StarSystem(id: 0, level: 1), StarSystem(id: 1), StarSystem(id: 2)]
    var active = 0
    var energy = 120.0
    var crystals = 0
    var research = 0
    var probeReturn: Date?
    var claims: Set<String> = []
    var defended = 0
    var mostWorlds = 0
    var highestEra = 0
    var updated = Date()
    var music = true
    var haptics = true
    var guides = true
    var system: StarSystem {
        get { systems[active] }
        set { systems[active] = newValue }
    }
    var bonus: Double { 1 + Double(research) * 0.08 }
    var income: Double { systems.reduce(0) { $0 + $1.total } * bonus }
    var scanCost: Double { 450 + Double(research) * 350 }
    var probeDuration: Double { min(180, 30 + Double(research)*10) }
    var goals: [Goal] {
        let level = systems.map(\.level).max() ?? 1
        return [
            Goal("orbit","globe.americas.fill","First orbit","Launch your first planet",mostWorlds,1,3),
            Goal("star","sun.max.fill","Stellar ignition","Upgrade a star to level 3",level,3,4),
            Goal("life","leaf.fill","A living world","Seed life on a planet",highestEra,1,4),
            Goal("trio","circle.hexagongrid.fill","Cosmic architect","Keep 3 planets in orbit",mostWorlds,3,6),
            Goal("probe","wave.3.right","Beyond the veil","Recover a black hole probe",research,1,5),
            Goal("guard","shield.fill","Guardian","Stop 3 asteroids",defended,3,8),
            Goal("city","building.2.fill","Skyline","Develop a world into a city",highestEra,3,6),
            Goal("four","sparkles","In harmony","Keep 4 planets in orbit",mostWorlds,4,8),
            Goal("civil","globe.europe.africa.fill","A new era","Build a civilization",highestEra,4,10),
            Goal("stars","star.fill","Stargazer","Ignite a second star",systems.filter{$0.level > 0}.count,2,12),
            Goal("hole","circle.dotted","Event horizon","Recover 6 probes",research,6,12),
            Goal("galaxy","infinity","Across the void","Ignite all 3 stars",systems.filter{$0.level > 0}.count,3,18)
        ]
    }
    var claimable: Int { goals.filter { !claims.contains($0.id) && $0.current >= $0.target }.count }
    mutating func claim(_ id: String) -> Bool {
        guard let goal = goals.first(where: { $0.id == id }), goal.current == goal.target, !claims.contains(id) else { return false }
        claims.insert(id)
        crystals += goal.reward
        return true
    }
    mutating func accrue(until now: Date) -> Double {
        let gain = income * min(8*3600, max(0,now.timeIntervalSince(updated)))
        energy += gain
        updated = max(updated,now)
        return gain
    }
    mutating func evolve(id: UUID) -> Bool {
        guard let i = system.worlds.firstIndex(where: {$0.id == id}) else { return false }
        let w = system.worlds[i]
        guard w.stage < 4, energy >= w.cost else { return false }
        energy -= w.cost
        systems[active].worlds[i].stage += 1
        highestEra = max(highestEra,w.stage+1)
        return true
    }
    mutating func visit(_ index: Int) -> Bool {
        guard systems.indices.contains(index) else { return false }
        if systems[index].level == 0 {
            guard crystals >= systems[index].starPrice else { return false }
            crystals -= systems[index].starPrice
            systems[index].level = 1
        }
        active = index
        return true
    }
    mutating func upgrade() -> Bool {
        guard system.level < 12, energy >= system.upgradePrice else { return false }
        energy -= system.upgradePrice
        systems[active].level += 1
        return true
    }
    mutating func probe(now: Date) -> Bool {
        if let due = probeReturn {
            guard now >= due else { return false }
            crystals += 5
            research += 1
            probeReturn = nil
        } else {
            guard energy >= scanCost else { return false }
            energy -= scanCost
            probeReturn = now.addingTimeInterval(probeDuration)
        }
        return true
    }
    // Fixed substeps prevent fast inner worlds from passing through each other.
    mutating func advance(_ dt: Double) -> [Vector] {
        var impacts: [Vector] = []
        var bodies = system.worlds
        let speed = sqrt(system.gravity)
        let n = max(1,Int(ceil(dt * 30)))
        for _ in 0..<n {
            var debris = Set<UUID>()
            for i in bodies.indices {
                let delta = bodies[i].orbit.angularVelocity * speed * dt / Double(n)
                bodies[i].orbit.mean = (bodies[i].orbit.mean + delta).truncatingRemainder(dividingBy: 2 * .pi)
                for j in 0..<i {
                    let p = bodies[i].orbit.position(), q = bodies[j].orbit.position()
                    if (p - q).length < 18 {
                        impacts.append((p+q)/2)
                        debris.insert(bodies[i].id); debris.insert(bodies[j].id)
                    }
                }
            }
            if !debris.isEmpty { bodies.removeAll { debris.contains($0.id) } }
        }
        systems[active].worlds = bodies
        return impacts
    }
}
