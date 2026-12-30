import SwiftUI

struct Rift: View {
    @ObservedObject var game: Game
    var body: some View {
        let u = game.universe
        let returnTime = u.probeReturn?.timeIntervalSinceNow ?? 0
        VStack(spacing:18) {
            HorizonArt().frame(height:292)
                .mask(LinearGradient(colors:[.clear,.white,.white,.white,.clear],startPoint:.top,endPoint:.bottom))
            VStack(spacing:9) {
                Text("The Rift").font(.rounded(34,.bold))
                Text("Supermassive black hole").smallCaps(.gold)
                Text("Send a probe to the edge of the event horizon. Each discovery boosts energy across all galaxies.")
                    .multilineTextAlignment(.center).font(.rounded(15,.medium)).foregroundStyle(Color.dim).padding(.top,5)
            }.padding(.horizontal,26)
            VStack(spacing:16) {
                HStack {
                    Metric(name:"Discoveries",value:"\(u.research)")
                    Divider().frame(height:30)
                    Metric(name:"Energy boost",value:"+\(u.research*8)%",tint:.aqua)
                }.padding(.vertical,17).glass(22,tint:.violet)
                VStack(spacing:16) {
                    HStack {
                        Text("Probe rewards").font(.rounded(17,.bold))
                        Spacer()
                        Gem()
                        Text("+5")
                        Bolt()
                        Text("+8%")
                    }.font(.rounded(16,.bold))
                    if returnTime > 0 {
                        ProgressView(value:max(0,1-returnTime/u.probeDuration)).tint(Color.violet)
                        Text("Scanning  ·  \(Int(ceil(returnTime)))s remaining").font(.rounded(16)).foregroundStyle(Color.violet)
                    } else {
                        let ready = u.probeReturn != nil
                        ActionButton(text:ready ? "Recover probe" : "Launch probe",symbol:ready ? "sparkles" : "paperplane.fill",
                                     cost:ready ? nil : u.scanCost,enabled:ready || u.energy >= u.scanCost) {
                            if game.universe.probe(now:Date()) { game.feedback(.medium); game.save() }
                        }
                        if !ready {
                            Text("\(Int(u.probeDuration))s flight  ·  \(number(u.energy)) energy available")
                                .font(.rounded(13,.medium)).foregroundStyle(Color.dim)
                        }
                    }
                }.padding(17).glass(22,tint:.violet)
            }.insetPage()
        }
    }
}

struct GalaxyDetails: View {
    @ObservedObject var game: Game
    var system: StarSystem
    var body: some View {
        let current = game.universe.active == system.id
        let locked = system.level == 0
        VStack(spacing:23) {
            GeometryReader { geo in
                Image("Spiral\(system.id)").resizable().scaledToFill()
                    .frame(width:geo.size.width,height:geo.size.height).clipped()
                    .mask(LinearGradient(colors:[.clear,.white,.white,.white,.clear],startPoint:.top,endPoint:.bottom))
            }.frame(height:271).blendMode(.screen)
            VStack(spacing:15) {
                Text(system.galaxy).font(.rounded(33,.bold))
                Text(system.stellarClass + "  ·  " + system.name).smallCaps(.aqua)
                Text(locked ? "Spend crystals to ignite \(system.name) and start building a second home for life among the stars." : "Your planets and star keep producing energy when you travel to another galaxy.")
                    .font(.rounded(16,.medium)).foregroundStyle(Color.dim).multilineTextAlignment(.center).padding(10)
                HStack {
                    Metric(name:"Production",value:"\(Int(system.multiplier))×",tint:.aqua)
                    Divider().frame(height:30)
                    Metric(name:"Planets",value:"\(system.worlds.count) / 4")
                    Divider().frame(height:30)
                    Metric(name:"Star level",value:locked ? "—" : "\(system.level)")
                }.padding(.vertical,18).glass()
                ActionButton(text:locked ? "Ignite star" : current ? "Return to system" : "Travel to \(system.name)",symbol:locked ? "sparkles" : "location.fill",cost:locked ? Double(system.starPrice) : nil,crystals:true,
                             enabled:!locked || game.universe.crystals >= system.starPrice) { game.enter(system.id) }
                HStack(spacing:6) { Gem(); Text("\(game.universe.crystals) crystals available").font(.rounded(15)) }
                if locked { Text("Complete goals or recover probes to earn crystals.").foregroundStyle(Color.dim).font(.rounded(14)).multilineTextAlignment(.center) }
            }.insetPage()
        }
    }
}

struct Settings: View {
    @ObservedObject var game: Game
    func binding(_ key: WritableKeyPath<Universe,Bool>) -> Binding<Bool> {
        Binding(get:{game.universe[keyPath:key]},set:{ value in
            game.universe[keyPath:key] = value
            game.save()
            if key == \.music { game.updateMusic() }
        })
    }
    var body: some View {
        VStack(spacing:19) {
            Portrait(kind:.azure,size:112).padding(.top,42).padding(.bottom,5)
            Text("ORBIVA").font(.rounded(24,.heavy)).tracking(6)
            VStack(spacing:18) {
                Toggle(isOn:binding(\.music)) { Label("Space music",systemImage:"waveform") }
                Divider()
                Toggle(isOn:binding(\.haptics)) { Label("Haptic feedback",systemImage:"iphone.radiowaves.left.and.right") }
                Divider()
                Toggle(isOn:binding(\.guides)) { Label("Orbit guides",systemImage:"circle.dotted") }
            }.tint(.blue).font(.rounded(17)).padding(20).glass()
            ActionButton(text:"Flight guide",symbol:"book",secondary:true) { game.go(.guide) }
        }
    }
}

struct FlightGuide: View {
    let instructions = [
        ("hand.draw","Launch a planet","Drag the waiting planet to the left or right. A longer drag gives it more speed. Release on a blue path, or move back to the start to cancel."),
        ("circle.dotted","Read your trajectory","Red means impact or escape. Gold warns of a crossing. Planets that collide are destroyed. Choose a different orbit or use Auto-launch for a circular path."),
        ("sun.max","Grow your star","Tap the star to harvest energy. Open Star to upgrade it, change gravity or buy a shield. Gravity adjusts orbital speeds while preserving existing paths."),
        ("leaf","Evolve worlds","Tap a planet to develop life and double its output. Change orbit lets you launch it again. A failed launch costs the entire planet."),
        ("shield","Defend your system","Tap an incoming asteroid or the intercept button before time runs out. A shield blocks one impact automatically. A hit costs up to 12% of your stored energy."),
        ("sparkles","Reach other galaxies","Claim crystals in Goals and scan the black hole in Explore. Use crystals to ignite new stars. All galaxies contribute to your energy total.")
    ]
    var body: some View {
        VStack(spacing:14) {
            ForEach(instructions.indices,id:\.self) { i in
                let entry = instructions[i]
                HStack(alignment:.top,spacing:14) {
                    Image(systemName:entry.0).font(.system(size:20)).foregroundStyle(Color.aqua).frame(width:26)
                    VStack(alignment:.leading,spacing:7) {
                        Text(entry.1).font(.rounded(18,.bold))
                        Text(entry.2).font(.rounded(15,.medium)).foregroundStyle(Color.dim).fixedSize(horizontal:false,vertical:true)
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }.padding(16).glass()
            }
        }.padding(.top,15)
    }
}
