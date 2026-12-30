import SwiftUI

struct WorldsScreen: View {
    @ObservedObject var game: Game
    var body: some View {
        let worlds = game.system.worlds.sorted { $0.orbit.axis < $1.orbit.axis }
        ScrollView(showsIndicators:false) {
            VStack(spacing:14) {
                PageTitle(name:"Worlds",caption:"\(worlds.count) of 4 orbits in \(game.system.name)")
                if worlds.isEmpty {
                    Portrait(kind:.terra,size:134).padding(.vertical,55)
                    Text("Your first world awaits").font(.rounded(22,.bold))
                    Text("Launch Terra from the system view to begin.").foregroundStyle(Color.dim).multilineTextAlignment(.center)
                    ActionButton(text:"Go to launch",symbol:"arrow.up.right") { game.switchTab(.system) }.padding(.top,18)
                } else {
                    ForEach(worlds) { world in
                        Button { game.go(.world(world.id)) } label: {
                            HStack(spacing:13) {
                                Portrait(kind:world.kind,size:world.kind == .aurelia ? 46 : 59,stage:world.stage)
                                    .frame(width:74,height:72)
                                VStack(alignment:.leading,spacing:6) {
                                    Text(world.kind.rawValue).font(.rounded(20,.bold))
                                    Text(world.era.name).font(.rounded(14,.medium)).foregroundStyle(Color.dim)
                                    HStack(spacing:4) {
                                        ForEach(0..<4) { i in
                                            Capsule().fill(i<world.stage ? Color.mintGlow : .white.opacity(0.13)).frame(width:16,height:4)
                                        }
                                    }
                                }
                                Spacer(minLength:0)
                                HStack(spacing:3) {
                                    Bolt(size:13)
                                    Text("+\(rate(world.output*game.system.multiplier*game.universe.bonus))/s").font(.rounded(14,.bold)).readable()
                                }
                                Image(systemName:"chevron.right").font(.system(size:12,weight:.bold)).foregroundStyle(Color.dim)
                            }.padding(.vertical,17).padding(.horizontal,15).glass(22)
                        }
                    }
                    if worlds.count < 4 {
                        ActionButton(text:"Form planet",symbol:"plus",enabled:game.flight == nil) { game.go(.forge) }
                    } else {
                        ActionButton(text:"Explore galaxies",symbol:"safari",secondary:true) { game.switchTab(.explore) }
                    }
                }
            }.insetPage()
        }
    }
}

struct GalaxyCard: View {
    let system: StarSystem
    var current: Bool
    var body: some View {
        HStack(spacing:0) {
            Image("Spiral\(system.id)").resizable().scaledToFill().frame(width:124,height:85)
                .mask(LinearGradient(colors:[.white,.white,.clear],startPoint:.leading,endPoint:.trailing)).blendMode(.screen)
            VStack(alignment:.leading,spacing:6) {
                Text(system.galaxy).font(.rounded(19,.bold)).readable()
                if system.level == 0 {
                    HStack(spacing:5) {
                        Gem(size:14)
                        Text("\(system.starPrice) to ignite").font(.rounded(14))
                    }.foregroundStyle(Color.violet)
                } else {
                    Text("\(system.name)  ·  Lv. \(system.level)").font(.rounded(14)).foregroundStyle(Color.dim)
                }
            }
            Spacer(minLength:4)
            Image(systemName:current ? "location.fill" : system.level == 0 ? "lock.fill" : "chevron.right")
                .font(.system(size:15,weight:.semibold)).foregroundStyle(current ? Color.aqua : Color.dim)
        }.padding(.trailing,18).clipShape(RoundedRectangle(cornerRadius:22))
            .glass(22,tint:current ? .aqua : .blueEdge,intensity:current ? 0.41 : 0.18)
    }
}

struct HorizonArt: View {
    var body: some View {
        GeometryReader { geo in
            Image("Horizon").resizable().scaledToFill()
                .frame(width:geo.size.width,height:geo.size.height).clipped()
        }
    }
}
struct ExploreScreen: View {
    @ObservedObject var game: Game
    var body: some View {
        ScrollView(showsIndicators:false) {
            VStack(alignment:.leading,spacing:12) {
                PageTitle(name:"Explore",caption:"Research the unknown. Ignite distant stars.")
                Button { game.go(.blackHole) } label: {
                    ZStack(alignment:.bottomLeading) {
                        HorizonArt()
                        LinearGradient(colors:[.clear,.black.opacity(0.08),.black.opacity(0.94)],startPoint:.top,endPoint:.bottom)
                        HStack(alignment:.bottom) {
                            VStack(alignment:.leading,spacing:6) {
                                Text("Black hole").smallCaps(.gold)
                                Text("The Rift").font(.rounded(25,.bold))
                            }
                            Spacer()
                            HStack(spacing:5) {
                                Text(game.universe.probeReturn == nil ? "Research" : game.universe.probeReturn! > Date() ? "Scanning" : "Collect")
                                Image(systemName:"arrow.up.right")
                            }.font(.rounded(14,.bold)).padding(11).background(.white.opacity(0.16),in:Capsule())
                        }.padding(17)
                    }.frame(height:177).clipShape(RoundedRectangle(cornerRadius:24))
                        .overlay(RoundedRectangle(cornerRadius:24).strokeBorder(Color.violet.opacity(0.42)))
                }
                HStack {
                    Text("Galaxies").font(.rounded(21,.bold))
                    Spacer()
                    Text("\(game.universe.systems.filter{$0.level>0}.count) / 3").font(.rounded(14)).foregroundStyle(Color.dim)
                }.padding(.top,7)
                ForEach(game.universe.systems) { s in
                    Button { game.go(.galaxy(s.id)) } label: { GalaxyCard(system:s,current:game.universe.active == s.id) }
                }
            }.insetPage()
        }
    }
}
struct GoalsScreen: View {
    @ObservedObject var game: Game
    var body: some View {
        let goals = game.universe.goals
        ScrollView(showsIndicators:false) {
            VStack(spacing:12) {
                PageTitle(name:"Goals",caption:"Earn crystals to unlock new galaxies.")
                VStack(spacing:12) {
                    HStack {
                        Text("Cosmic journey").font(.rounded(18,.bold))
                        Spacer()
                        Text("\(game.universe.claims.count) / \(goals.count)").foregroundStyle(Color.violet)
                    }
                    HStack(spacing:4) {
                        ForEach(0..<goals.count,id:\.self) { i in
                            Capsule().fill(i<game.universe.claims.count ? Color.violet : .white.opacity(0.13)).frame(height:6)
                        }
                    }
                }.padding(18).glass(22,tint:.violet,intensity:0.38).padding(.bottom,5)
                ForEach(goals.sorted { priority($0) < priority($1) }) { goal in
                    let claimed = game.universe.claims.contains(goal.id)
                    let done = goal.current == goal.target
                    HStack(spacing:12) {
                        Image(systemName:goal.icon).font(.system(size:19,weight:.semibold))
                            .foregroundStyle(done ? Color.mintGlow : .aqua)
                            .frame(width:42,height:42).background((done ? Color.mint : Color.blue).opacity(0.14),in:Circle())
                        VStack(alignment:.leading,spacing:6) {
                            Text(goal.name).font(.rounded(17,.bold)).readable()
                            Text(goal.detail).font(.rounded(13,.medium)).foregroundStyle(Color.dim).fixedSize(horizontal:false,vertical:true)
                            if !done,goal.target > 1 {
                                Text("\(goal.current) / \(goal.target)").font(.rounded(12,.bold)).foregroundStyle(Color.aqua)
                            }
                        }
                        Spacer(minLength:0)
                        if claimed {
                            Image(systemName:"checkmark.circle.fill").font(.title2).foregroundStyle(Color.mintGlow)
                        } else {
                            Button {
                                if game.universe.claim(goal.id) { game.feedback(.medium); game.save() }
                            } label: {
                                VStack(spacing:4) {
                                    HStack(spacing:5) {
                                        Gem(size:17)
                                        Text("+\(goal.reward)").font(.rounded(15,.bold))
                                    }
                                    if done { Text("Claim").font(.rounded(12,.bold)).foregroundStyle(Color.mintGlow) }
                                }.frame(width:64,height:50).glass(15,tint:done ? .mintGlow : .violet,intensity:done ? 0.52 : 0.16)
                            }.disabled(!done)
                        }
                    }.padding(15).glass(22,tint:done ? .mintGlow : .blueEdge).opacity(claimed ? 0.67 : 1)
                }
            }.insetPage()
        }
    }
    func priority(_ g: Goal) -> Int { game.universe.claims.contains(g.id) ? 2 : g.current == g.target ? 0 : 1 }
}
