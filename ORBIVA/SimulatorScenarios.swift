#if DEBUG && targetEnvironment(simulator)
import Foundation

// Reproducible, disposable simulator saves for UI regression tests. No changes to player storage.
extension Game {
    func configureScenario(_ scenario: String) {
        universe = Universe()
        if scenario == "new" { return }
        universe.energy = 8640
        universe.crystals = 36
        universe.system.level = 5
        universe.research = 3
        universe.mostWorlds = 3
        universe.highestEra = 3
        universe.defended = 2
        universe.claims = ["orbit","star","life"]
        universe.system.worlds = [
            World(kind:.cinder,orbit:.circle(77,angle:3.58),stage:1),
            World(kind:.terra,orbit:.circle(116,angle:0.91),stage:3),
            World(kind:.aurelia,orbit:.circle(155,angle:5.60),stage:2)
        ]
        switch scenario {
        case "settings": screen = .settings
        case "world": screen = .world(system.worlds[1].id)
        case "star": screen = .star
        case "forge":
            universe.system.worlds[2].kind = .frost
            screen = .forge
        case "launch":
            universe.system.worlds.remove(at:1)
            pad = LaunchPad(kind:.terra,radius:116,stroke:Vector(88,0))
        case "defend":
            _ = universe.visit(1)
            universe.system.level = 4
            universe.system.worlds = [
                World(kind:.cinder,orbit:.circle(77,angle:2.06),stage:1),
                World(kind:.shard,orbit:.circle(116,angle:4.44),stage:2),
                World(kind:.aurelia,orbit:.circle(155,angle:2.94),stage:2)
            ]
            threatIn = 13
        case "explore": tab = .explore
        case "hole": tab = .explore; screen = .blackHole
        case "galaxy": tab = .explore; screen = .galaxy(1)
        case "goals": tab = .goals
        case "worlds": tab = .worlds
        case "full":
            universe.system.worlds.append(World(kind:.azure,orbit:.circle(194,angle:2.61),stage:1))
            universe.mostWorlds = 4
        default: break
        }
    }
}
#endif
