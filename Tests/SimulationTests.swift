// Run from the project root using swiftc ORBIVA/Universe.swift Tests/SimulationTests.swift -o /tmp/orbiva-check && /tmp/orbiva-check
import Foundation

@main
struct SimulationTests {
    static func main() throws {
        for gravity in [0.75,1,1.25,1.5] {
            for radius in Orbit.lanes {
                for direction in [-1.0,1.0] {
                    let shot = Launch(radius:radius,stroke:Vector(88*sqrt(gravity)*direction,0),gravity:gravity,neighbors:[])
                    precondition(shot.outcome == .orbit && !shot.crossing)
                    let orbit = shot.orbit!
                    precondition(abs(orbit.axis-radius) < 1e-6)
                    precondition((orbit.position() - Vector(0,radius)).length < 1e-6)
                    precondition(orbit.position(after:0.1,gravity:gravity).x * direction > 0)
                    precondition((shot.path.first! - shot.path.last!).length < 1e-6)
                }
            }
        }
        let crash = Launch(radius:116,stroke:Vector(0,-75),gravity:1,neighbors:[])
        let escape = Launch(radius:116,stroke:Vector(170,0),gravity:1,neighbors:[])
        precondition(crash.outcome == .impact && crash.path.last!.length < 53)
        precondition(escape.outcome == .escape && escape.path.last!.length > 208)
        let oblique = Launch(radius:116,stroke:Vector(82,-24),gravity:1,neighbors:[.circle(155)])
        precondition(oblique.orbit!.eccentricity > 0.1 && oblique.crossing)
        precondition((oblique.orbit!.position()-Vector(0,116)).length < 1e-6)

        var u = Universe()
        let start = u.updated
        precondition(!u.claim("orbit"))
        precondition(!u.visit(1) && u.active == 0)
        precondition(u.system.price(.terra) == 0 && u.system.nextRadius == 116)
        precondition(u.accrue(until:start.addingTimeInterval(-30)) == 0)
        precondition(u.accrue(until:start.addingTimeInterval(10*3600)) == 8*3600*2)
        precondition(u.accrue(until:start.addingTimeInterval(10*3600)) == 0)
        for k in WorldKind.allCases.prefix(4) {
            let r = u.system.nextRadius
            precondition(!u.system.worlds.contains { abs($0.orbit.axis - r) < 30 })
            u.system.worlds.append(World(kind:k,orbit:.circle(r)))
        }
        precondition(u.advance(180).isEmpty)
        let first = u.system.worlds.first!
        for _ in 0..<4 { precondition(u.evolve(id:first.id)) }
        precondition(!u.evolve(id:first.id) && u.highestEra == 4)
        precondition(u.claim("civil") && !u.claim("civil") && u.crystals == 10)
        precondition(u.upgrade() && u.system.level == 2)
        precondition(u.probe(now:start))
        precondition(!u.probe(now:start.addingTimeInterval(1)))
        precondition(u.probe(now:start.addingTimeInterval(31)) && u.research == 1)
        precondition(u.crystals == 15 && u.probeReturn == nil)
        u.crystals = 24
        let single = u.income
        precondition(u.visit(1) && u.crystals == 0 && u.income > single)
        precondition(u.visit(0) && u.system.worlds.count == 4 && u.visit(1))
        u.system.worlds = [World(kind:.terra,orbit:.circle(100,angle:0)),
                           World(kind:.cinder,orbit:.circle(100,angle:.pi,direction:1))]
        precondition(u.advance(10).count == 1 && u.system.worlds.isEmpty)
        let data = try JSONEncoder().encode(u)
        let restored = try JSONDecoder().decode(Universe.self,from:data)
        precondition(restored.income == u.income && restored.claims == u.claims)
        precondition(restored.systems[0].worlds.first?.id == first.id)
        print("Orbit, collision, economy, travel, research, offline and save checks passed.")
    }
}
