import SwiftUI
import Combine

enum SectionTab: String, CaseIterable {
    case system = "System", worlds = "Worlds", explore = "Explore", goals = "Goals"
    var symbol: String {
        switch self {
        case .system: return "sun.max"
        case .worlds: return "globe.americas"
        case .explore: return "safari"
        case .goals: return "trophy"
        }
    }
}

enum Screen: Equatable {
    case main, star, forge, world(UUID), blackHole, settings, galaxy(Int), guide
}

struct LaunchPad {
    let kind: WorldKind
    var radius: Double
    var existing: World?
    var stroke: Vector?
    func trajectory(in system: StarSystem) -> Launch {
        Launch(radius:radius, stroke:stroke ?? Vector(88 * sqrt(system.gravity),0),
               gravity:system.gravity, neighbors:system.worlds.filter{$0.id != existing?.id}.map(\.orbit))
    }
}

struct Burst {
    var position: Vector
    var start: Double
    var good: Bool
}

struct Flight {
    var kind: WorldKind
    var path: [Vector]
    var start: Double
    var outcome: Launch.Outcome
    func position(_ now: Double) -> Vector {
        let f = min(Double(path.count-1),max(0,(now-start)/1.8)*Double(path.count-1))
        let i = Int(f)
        return path[i] + (path[min(i+1,path.count-1)] - path[i]) * (f - Double(i))
    }
}

final class Motion: ObservableObject {
    @Published var time: Double = 0
}

final class Game: ObservableObject {
    var universe: Universe
    var system: StarSystem { universe.system }
    @Published var tab: SectionTab = .system
    @Published var screen: Screen = .main
    @Published var pad: LaunchPad?
    @Published var paused = false
    @Published var toast: String?
    @Published var away: Double = 0
    @Published var flight: Flight?
    var bursts: [Burst] = []
    let motion = Motion()
    var threatIn: Double = 92
    var threat: Bool { threatIn <= 14 }
    var meteor: Vector {
        let r = 43 + max(0,threatIn)*12
        return Vector(r*0.76, -r*0.65)
    }
    private var toastEnd = Date.distantPast
    private var observation: AnyCancellable?
    private let music = Soundtrack()
    private var lastTime: TimeInterval = 0
    private var refresh: Double = 0
    private var lastSave = Date()
    private var pulseTime = Date.distantPast
    private var isPreview = false
    private static let key = "orbiva.universe.1"
    private static func load() -> Universe {
        guard let data = UserDefaults.standard.data(forKey:key),
              let save = try? JSONDecoder().decode(Universe.self,from:data),
              save.systems.count == 3, save.systems.indices.contains(save.active) else { return Universe() }
        return save
    }

    init() {
        universe = Self.load()
        #if DEBUG && targetEnvironment(simulator)
        if let scenario = ProcessInfo.processInfo.environment["ORBIT_SCENE"] {
            isPreview = true
            configureScenario(scenario)
        }
        #endif
        if system.worlds.isEmpty, pad == nil { pad = LaunchPad(kind:.terra,radius:116) }
    }
    func start() {
        guard observation == nil else { return }
        let now = Date()
        if now.timeIntervalSince(universe.updated) > 60 {
            away = universe.accrue(until:now)
        } else { _ = universe.accrue(until:now) }
        save()
        lastTime = CACurrentMediaTime()
        observation = Timer.publish(every:1.0/30,on:.main,in:.common).autoconnect().sink { [weak self] _ in
            self?.tick()
        }
        updateMusic()
    }
    func stop() {
        observation?.cancel()
        observation = nil
        _ = universe.accrue(until:Date())
        save()
        Task { await music.setPlaying(false) }
    }
    func updateMusic() {
        let active = universe.music
        Task { await music.setPlaying(active) }
    }
    func save() {
        if !isPreview, let data = try? JSONEncoder().encode(universe) {
            UserDefaults.standard.set(data,forKey:Self.key)
        }
        lastSave = Date()
        objectWillChange.send()
    }
    private func tick() {
        let now = CACurrentMediaTime()
        let dt = min(0.1,now - lastTime)
        lastTime = now
        let date = Date()
        if now >= refresh {
            _ = universe.accrue(until:date)
            refresh = now + 0.2
            if toast != nil, date > toastEnd { toast = nil }
            if date.timeIntervalSince(lastSave) > 10 { save() }
            objectWillChange.send()
        }
        guard tab == .system, screen == .main, away == 0 else { return }
        motion.time += dt
        bursts.removeAll { motion.time - $0.start > 1.25 }
        if let f = flight, motion.time - f.start >= 1.8 {
            burst(f.position(motion.time),good:false)
            message(f.outcome == .impact ? "Star impact · Try a stronger swipe" : "Lost in space · Try a shorter swipe")
            flight = nil
            if system.worlds.isEmpty { pad = LaunchPad(kind:.terra,radius:116) }
        }
        guard !paused, pad == nil, !system.worlds.isEmpty else { return }
        let impacts = universe.advance(dt)
        if !impacts.isEmpty {
            for p in impacts { burst(p,good:false) }
            message("Planet collision · Orbits crossed")
            save()
            if system.worlds.isEmpty { pad = LaunchPad(kind:.terra,radius:116) }
        }
        threatIn -= dt
        if threatIn <= 3 && system.shield {
            universe.system.shield = false
            intercept()
        } else if threatIn <= 0 {
            let lost = min(universe.energy*0.12,universe.income*30).rounded(.down)
            universe.energy -= lost
            burst(meteor,good:false)
            message("Asteroid impact · −\(number(lost)) energy")
            threatIn = 110
            save()
        }
    }
    func message(_ text: String) {
        toast = text
        toastEnd = Date().addingTimeInterval(2.4)
    }
    func feedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        if universe.haptics { UIImpactFeedbackGenerator(style:style).impactOccurred() }
    }
    func burst(_ position: Vector,good: Bool) {
        bursts.append(Burst(position:position,start:motion.time,good:good))
        feedback(good ? .medium : .heavy)
    }
    func go(_ destination: Screen) {
        feedback()
        withAnimation(.easeInOut(duration:0.22)) { screen = destination }
    }
    func switchTab(_ to: SectionTab) {
        feedback()
        withAnimation(.easeInOut(duration:0.2)) {
            screen = .main
            tab = to
        }
    }
    func collect() {
        let now = Date()
        guard now.timeIntervalSince(pulseTime) > 0.23 else { return }
        pulseTime = now
        let amount = max(2,system.starPower*system.multiplier)
        universe.energy += amount
        burst(.zero,good:true)
        message("+\(number(amount)) energy")
    }
    func prepare(_ kind: WorldKind, existing: World? = nil) {
        let radius = existing == nil ? system.nextRadius : Orbit.lanes.min { abs($0 - existing!.orbit.axis) < abs($1 - existing!.orbit.axis) }!
        pad = LaunchPad(kind:kind,radius:radius,existing:existing)
        paused = false
        switchTab(.system)
    }
    func launch(auto: Bool = false) {
        guard var pad, flight == nil else { return }
        if auto { pad.stroke = nil }
        let result = pad.trajectory(in:system)
        if auto && result.crossing {
            message("Choose a clear orbit first")
            return
        }
        if let world = pad.existing {
            universe.system.worlds.removeAll { $0.id == world.id }
        } else {
            guard system.worlds.count < 4, system.remaining.contains(pad.kind) else { self.pad = nil; return }
            let cost = system.price(pad.kind)
            guard universe.energy >= cost else { message("More energy needed"); return }
            universe.energy -= cost
        }
        self.pad = nil
        paused = false
        if let orbit = result.orbit {
            var planet = pad.existing ?? World(kind:pad.kind,orbit:orbit)
            planet.orbit = orbit
            universe.system.worlds.append(planet)
            universe.mostWorlds = max(universe.mostWorlds,system.worlds.count)
            burst(orbit.position(),good:true)
            message(result.crossing ? "Orbit crossing · Collision possible" : "\(pad.kind.rawValue) is in orbit")
        } else {
            flight = Flight(kind:pad.kind,path:result.path,start:motion.time,outcome:result.outcome)
            feedback(.medium)
        }
        save()
    }
    func intercept() {
        guard threat else { return }
        let amount = (universe.income * 12).rounded()
        universe.energy += amount
        universe.defended += 1
        burst(meteor,good:true)
        threatIn = 110
        message("Asteroid stopped · +\(number(amount)) energy")
        save()
    }
    func chargeShield() {
        guard !system.shield,universe.energy >= 150 else { message("Shield needs 150 energy"); return }
        universe.energy -= 150
        universe.system.shield = true
        feedback()
        message("Shield armed for one impact")
        save()
    }
    func enter(_ index: Int) {
        guard universe.visit(index) else { return }
        threatIn = 92
        paused = false
        flight = nil
        bursts = []
        pad = system.worlds.isEmpty ? LaunchPad(kind:.terra,radius:116) : nil
        switchTab(.system)
        save()
    }
    func adjustGravity(_ value: Double) {
        universe.system.gravity = value
        feedback()
        save()
    }
    var launchCost: Double {
        guard let pad, pad.existing == nil else { return 0 }
        return system.price(pad.kind)
    }
}
