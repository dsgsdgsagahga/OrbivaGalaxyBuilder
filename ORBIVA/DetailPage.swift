import SwiftUI

struct DetailPage: View {
    @ObservedObject var game: Game
    var compact: Bool
    var title: String {
        switch game.screen {
        case .star: return "Star controls"
        case .world: return "Planet details"
        case .blackHole: return "Black hole"
        case .settings: return "Settings"
        case .guide: return "Flight guide"
        case .forge: return "Form planet"
        case .galaxy: return "Galaxy"
        case .main: return ""
        }
    }
    var body: some View {
        VStack(spacing:0) {
            DetailBar(title:title) { game.go(.main) }
            ScrollView(showsIndicators:false) {
                switch game.screen {
                case let .world(id):
                    if let world = game.system.worlds.first(where: { $0.id == id }) {
                        WorldDetails(game:game,world:world,compact:compact).insetPage()
                    }
                case .star: StarDetails(game:game,compact:compact).insetPage()
                case .forge: Forge(game:game,compact:compact).insetPage()
                case .blackHole: Rift(game:game)
                case .galaxy(let id): GalaxyDetails(game:game,system:game.universe.systems[id])
                case .settings: Settings(game:game).insetPage()
                case .guide: FlightGuide().insetPage()
                case .main: EmptyView()
                }
            }
        }
    }
}
struct Metric: View {
    let name: String
    let value: String
    var tint: Color = .white
    var body: some View {
        VStack(spacing:6) {
            Text(name).font(.rounded(13,.medium)).foregroundStyle(Color.dim)
            Text(value).font(.rounded(18,.bold)).foregroundStyle(tint)
        }.readable().frame(maxWidth:.infinity)
    }
}
struct Wallet: View {
    @ObservedObject var game: Game
    var body: some View {
        HStack(spacing:6) {
            Bolt(size:15)
            Text(number(game.universe.energy)).font(.rounded(15,.bold)).monospacedDigit()
            Text("available").font(.rounded(14,.medium)).foregroundStyle(Color.dim)
        }
    }
}
struct WorldDetails: View {
    @ObservedObject var game: Game
    let world: World
    var compact: Bool
    var body: some View {
        let w = world
        VStack(spacing:compact ? 14 : 19) {
            let diameter: CGFloat = w.kind == .aurelia ? 149 : compact ? 148 : 195
            Portrait(kind:w.kind,size:diameter,stage:w.stage).frame(height:compact ? 179 : 235).padding(.top,13)
            VStack(spacing:6) {
                Text(w.kind.rawValue).font(.rounded(34,.bold))
                Text(w.kind.climate).smallCaps(.aqua)
            }
            HStack(spacing:0) {
                Metric(name:"Energy",value:"+\(rate(w.output * game.system.multiplier*game.universe.bonus))/s",tint:.aqua)
                Divider().frame(height:30)
                Metric(name:"Population",value:w.era.population)
                Divider().frame(height:30)
                Metric(name:"Orbit",value:"\(Int(w.orbit.axis.rounded())) AU")
            }.padding(.vertical,17).glass()
            VStack(alignment:.leading,spacing:15) {
                HStack {
                    Text("Evolution").font(.rounded(19,.bold))
                    Spacer()
                    Text(w.era.name).font(.rounded(15,.bold)).foregroundStyle(Color.mintGlow)
                }
                HStack(spacing:0) {
                    ForEach(Era.allCases,id:\.rawValue) { e in
                        let reached = w.stage >= e.rawValue
                        if e != .barren {
                            Rectangle().fill(reached ? Color.mintGlow.opacity(0.65) : .white.opacity(0.14)).frame(height:2)
                        }
                        Image(systemName:e.icon).font(.system(size:16,weight:.semibold))
                            .foregroundStyle(reached ? Color.mintGlow : .dim)
                            .frame(width:38,height:38)
                            .background(reached ? Color.mint.opacity(0.17) : .white.opacity(0.07),in:Circle())
                            .overlay(Circle().strokeBorder(w.era == e ? Color.mintGlow : .clear))
                    }
                }
                if w.stage < 4 {
                    ActionButton(text:w.era.action,cost:w.cost,enabled:game.universe.energy >= w.cost,height:51) {
                        if game.universe.evolve(id:w.id) { game.feedback(.medium); game.save() }
                    }
                    Text("Doubles energy output  ·  \(number(game.universe.energy)) available")
                        .font(.rounded(13,.medium)).foregroundStyle(Color.dim).readable().frame(maxWidth:.infinity)
                } else {
                    Text("This civilization has reached its full potential.").font(.rounded(14)).foregroundStyle(Color.dim)
                }
            }.padding(18).glass()
            Button { game.prepare(w.kind,existing:w) } label: {
                Label("Change orbit",systemImage:"arrow.triangle.2.circlepath").font(.rounded(16,.bold)).foregroundStyle(Color.aqua)
                    .padding(.vertical,7)
            }
        }
    }
}

struct StarDetails: View {
    @ObservedObject var game: Game
    var compact: Bool
    var body: some View {
        let s = game.system
        VStack(spacing:compact ? 11 : 13) {
            Portrait(kind:nil,size:compact ? 104 : 135,sun:s.id)
                .frame(width:compact ? 380 : 465,height:compact ? 186 : 222)
                .mask(LinearGradient(stops:[.init(color:.clear,location:0),.init(color:.white,location:0.14),.init(color:.white,location:0.86),.init(color:.clear,location:1)],startPoint:.top,endPoint:.bottom))
                .frame(width:200,height:compact ? 168 : 208)
            VStack(spacing:6) {
                Text(s.name).font(.rounded(32,.bold))
                Text("\(s.stellarClass)  ·  Level \(s.level)").smallCaps(.gold)
            }
            HStack(spacing:0) {
                Metric(name:"Star energy",value:"+\(rate(s.starPower*s.multiplier*game.universe.bonus))/s",tint:.gold)
                Divider().frame(height:30)
                Metric(name:"System total",value:"+\(rate(s.total*game.universe.bonus))/s",tint:.aqua)
            }.padding(.vertical,15).glass(22,tint:.gold)
            ActionButton(text:s.level == 12 ? "Maximum level" : "Upgrade star",symbol:"arrow.up.circle",cost:s.level == 12 ? nil : s.upgradePrice,enabled:s.level < 12 && game.universe.energy >= s.upgradePrice) {
                if game.universe.upgrade() { game.feedback(.medium); game.save() }
            }
            VStack(alignment:.leading,spacing:12) {
                HStack {
                    Text("Gravity").font(.rounded(19,.bold))
                    Spacer()
                    Text(String(format:"%.2f×",s.gravity)).font(.rounded(17,.bold)).foregroundStyle(Color.aqua)
                }
                HStack(spacing:7) {
                    ForEach([0.75,1,1.25,1.5],id:\.self) { value in
                        Button { game.adjustGravity(value) } label: {
                            Text(String(format:"%.2f×",value)).font(.rounded(14,.bold)).readable().frame(maxWidth:.infinity).frame(height:37)
                                .foregroundStyle(value == s.gravity ? Color.aqua : Color.dim)
                                .glass(12,tint:.aqua,intensity:value == s.gravity ? 0.66 : 0.1)
                        }
                    }
                }
                Text("Higher gravity speeds up orbits and requires a stronger launch.").font(.rounded(14,.medium)).foregroundStyle(Color.dim)
                    .fixedSize(horizontal:false,vertical:true)
            }.padding(16).glass()
            ActionButton(text:s.shield ? "Shield charged" : "Charge shield",symbol:"shield.fill",cost:s.shield ? nil : 150,enabled:!s.shield && game.universe.energy >= 150,secondary:true,height:52) { game.chargeShield() }
            HStack {
                Text("Stops one asteroid").foregroundStyle(Color.dim).font(.rounded(13))
                Spacer()
                Wallet(game:game)
            }.readable()
        }
    }
}

struct Forge: View {
    @ObservedObject var game: Game
    var compact: Bool
    @State private var selected: WorldKind?
    var body: some View {
        let kinds = game.system.remaining
        let kind = selected ?? kinds.first ?? .terra
        let cost = game.system.price(kind)
        VStack(spacing:compact ? 12 : 18) {
            Wallet(game:game).padding(.top,10)
            Portrait(kind:kind,size:kind == .aurelia ? 149 : compact ? 144 : 198)
                .frame(height:compact ? 172 : 244).id(kind)
            VStack(spacing:8) {
                Text(kind.rawValue).font(.rounded(32,.bold))
                Text(kind.climate).smallCaps(.aqua)
                Text(kind.habitat).font(.rounded(15,.medium)).foregroundStyle(Color.dim).multilineTextAlignment(.center)
                    .padding(.horizontal,15).frame(minHeight:44)
            }
            HStack(spacing:6) {
                ForEach(kinds,id:\.self) { k in
                    Button { game.feedback(); withAnimation(.easeInOut(duration:0.22)) { selected = k } } label: {
                        Portrait(kind:k,size:k == .aurelia ? 21 : compact ? 27 : 32)
                            .frame(maxWidth:.infinity).frame(height:61)
                            .glass(17,tint:.aqua,intensity:k == kind ? 0.8 : 0.14)
                    }.accessibilityLabel(k.rawValue).accessibilityAddTraits(k == kind ? .isSelected : [])
                }
            }
            HStack(spacing:0) {
                Metric(name:"Base energy",value:"+\(rate(kind.output*game.system.multiplier*game.universe.bonus))/s",tint:.aqua)
                Divider().frame(height:30)
                Metric(name:"Suggested orbit",value:"\(Int(game.system.nextRadius)) AU")
            }.padding(.vertical,17).glass()
            ActionButton(text:"Set orbit",symbol:"arrow.up.right.circle",cost:cost,enabled:game.universe.energy >= cost && game.flight == nil) { game.prepare(kind) }
            Text("Energy is spent on launch, even if the orbit fails.").font(.rounded(13,.medium)).foregroundStyle(Color.dim).multilineTextAlignment(.center)
        }
    }
}
