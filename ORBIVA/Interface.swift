import SwiftUI

extension Color {
    static let aqua = Color(red:0.31,green:0.88,blue:1)
    static let violet = Color(red:0.73,green:0.54,blue:1)
    static let mintGlow = Color(red:0.31,green:0.97,blue:0.73)
    static let gold = Color(red:1,green:0.74,blue:0.35)
    static let alert = Color(red:1,green:0.41,blue:0.32)
    static let dim = Color(red:0.65,green:0.70,blue:0.82)
    static let panel = Color(red:0.055,green:0.075,blue:0.15)
    static let deep = Color(red:0.018,green:0.026,blue:0.068)
    static let blueEdge = Color(red:0.42,green:0.69,blue:1)
}
extension Font {
    static func rounded(_ n: CGFloat,_ weight: Weight = .semibold) -> Font {
        .system(size:n,weight:weight,design:.rounded)
    }
}
func number(_ value: Double) -> String {
    if value >= 1e9 { return String(format:"%.2fB",value/1e9) }
    if value >= 1e6 { return String(format:"%.2fM",value/1e6) }
    if value >= 10000 { return String(format:"%.1fK",value/1000) }
    return Int(value).formatted(.number.locale(Locale(identifier:"en_US")))
}
func rate(_ value: Double) -> String {
    value < 1000 && value.rounded() != value ? String(format:"%.1f",value) : number(value)
}

extension View {
    func glass(_ radius: CGFloat = 22, tint: Color = .blueEdge, intensity: Double = 0.22) -> some View {
        let shape = RoundedRectangle(cornerRadius:radius,style:.continuous)
        return background {
            shape.fill(Color.panel.opacity(0.82))
                .overlay(shape.fill(LinearGradient(colors:[tint.opacity(intensity*0.36),.clear],startPoint:.topLeading,endPoint:.bottomTrailing)))
                .overlay(shape.strokeBorder(LinearGradient(colors:[tint.opacity(intensity+0.12),tint.opacity(intensity*0.62)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:0.9))
        }
    }
    func smallCaps(_ color: Color = .dim) -> some View {
        font(.rounded(11,.bold)).tracking(1.7).textCase(.uppercase).foregroundStyle(color)
    }
    func readable() -> some View { lineLimit(1).minimumScaleFactor(0.72) }
    func insetPage() -> some View { padding(.horizontal,20).padding(.bottom,18) }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(Rectangle()).scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.76 : 1)
            .animation(.easeOut(duration:0.14),value:configuration.isPressed)
    }
}

struct Gem: View {
    var size: CGFloat = 18
    var body: some View {
        Canvas { context, rect in
            let a = CGPoint(x:rect.width*0.50,y:0), b = CGPoint(x:rect.width,y:rect.height*0.46)
            let c = CGPoint(x:rect.width*0.5,y:rect.height), d = CGPoint(x:0,y:rect.height*0.46)
            let m = CGPoint(x:rect.width*0.42,y:rect.height*0.56)
            for (p,q,color) in [(d,a,Color(red:0.85,green:0.71,blue:1)),(a,b,Color.violet),(b,c,Color(red:0.47,green:0.23,blue:1)),(c,d,Color(red:0.63,green:0.35,blue:1))] {
                var path = Path()
                path.move(to:m); path.addLine(to:p); path.addLine(to:q); path.closeSubpath()
                context.fill(path,with:.color(color))
            }
        }.frame(width:size*0.79,height:size).shadow(color:.violet.opacity(0.75),radius:6).accessibilityLabel("Crystals")
    }
}
struct Bolt: View {
    var size: CGFloat = 17
    var body: some View {
        Image(systemName:"bolt.fill").font(.system(size:size,weight:.heavy))
            .foregroundStyle(LinearGradient(colors:[.white,.aqua,.cyan],startPoint:.top,endPoint:.bottom))
            .shadow(color:.cyan.opacity(0.85),radius:5).accessibilityLabel("Energy")
    }
}
struct RoundButton: View {
    let icon: String
    var tint: Color = .white
    var label: String
    let action: () -> Void
    var body: some View {
        Button(action:action) {
            Image(systemName:icon).font(.system(size:18,weight:.semibold)).foregroundStyle(tint)
                .frame(width:44,height:44).glass(22,tint:tint == .white ? .blueEdge : tint)
        }.accessibilityLabel(label)
    }
}
struct ActionButton: View {
    var text: String
    var symbol: String? = nil
    var cost: Double? = nil
    var crystals = false
    var enabled = true
    var secondary = false
    var height: CGFloat = 56
    var action: () -> Void
    var body: some View {
        Button(action:action) {
            HStack(spacing:8) {
                if let symbol { Image(systemName:symbol).font(.system(size:17,weight:.bold)) }
                Text(text).font(.rounded(17,.bold)).readable()
                if let cost {
                    Spacer(minLength:4)
                    HStack(spacing:5) {
                        if crystals { Gem(size:17) } else { Bolt(size:15) }
                        Text(number(cost)).font(.rounded(15,.bold))
                    }.padding(.vertical,6).padding(.horizontal,11).background(.black.opacity(0.28),in:Capsule())
                }
            }
            .padding(.horizontal,16).frame(maxWidth:.infinity).frame(height:height)
            .background {
                let shape = RoundedRectangle(cornerRadius:19,style:.continuous)
                if secondary {
                    shape.fill(Color.panel).glass(19)
                } else {
                    shape.fill(LinearGradient(colors:[Color(red:0.05,green:0.61,blue:0.97),Color(red:0.23,green:0.39,blue:1),Color(red:0.47,green:0.25,blue:0.98)],startPoint:.topLeading,endPoint:.bottomTrailing))
                        .overlay(shape.strokeBorder(.white.opacity(0.28),lineWidth:1))
                        .shadow(color:.blue.opacity(0.28),radius:15,y:4)
                }
            }
        }.disabled(!enabled).opacity(enabled ? 1 : 0.48)
    }
}

struct Sky: View {
    var active: Int
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                Image("DeepSky").resizable().scaledToFill().hueRotation(.degrees([0,44,-27][active]))
                    .frame(width:geo.size.width,height:geo.size.height).clipped()
                LinearGradient(colors:[.deep.opacity(0.58),.clear,.deep.opacity(0.52)],startPoint:.top,endPoint:.bottom)
                RadialGradient(colors:[.blue.opacity(0.085),.clear],center:.center,startRadius:5,endRadius:geo.size.width*0.7)
            }
        }.ignoresSafeArea().allowsHitTesting(false)
    }
}

struct Resources: View {
    @ObservedObject var game: Game
    var body: some View {
        HStack(spacing:9) {
            HStack(spacing:6) {
                Bolt(size:18)
                Text(number(game.universe.energy)).font(.rounded(18,.bold)).monospacedDigit()
                Text("+\(rate(game.universe.income))/s").font(.rounded(13,.bold)).foregroundStyle(Color.aqua)
            }.readable().padding(.horizontal,13).frame(height:42).glass(22,tint:.aqua,intensity:0.25)
            HStack(spacing:7) {
                Gem(size:20)
                Text(number(Double(game.universe.crystals))).font(.rounded(17,.bold)).readable()
            }.padding(.horizontal,13).frame(height:42).glass(22,tint:.violet,intensity:0.31)
            Spacer(minLength:0)
            RoundButton(icon:"gearshape", label:"Settings") { game.go(.settings) }
        }.padding(.horizontal,20).padding(.vertical,6)
    }
}

struct NavigationBar: View {
    @ObservedObject var game: Game
    let compact: Bool
    let openPrivacy: () -> Void
    var body: some View {
        HStack(spacing:0) {
            ForEach(SectionTab.allCases,id:\.self) { item in
                let selected = item == game.tab
                Button { game.switchTab(item) } label: {
                    VStack(spacing:5) {
                        Image(systemName:item.symbol + (selected ? ".fill" : ""))
                            .font(.system(size:compact ? 20 : 23,weight:.medium))
                            .frame(height:25)
                            .shadow(color:.aqua.opacity(selected ? 0.55 : 0),radius:8)
                            .overlay(alignment:.topTrailing) {
                                if item == .goals && game.universe.claimable > 0 {
                                    Circle().fill(Color.gold).frame(width:7,height:7).offset(x:7,y:-1)
                                }
                            }
                        Text(item.rawValue).font(.rounded(compact ? 11 : 12,.semibold))
                    }.foregroundStyle(selected ? Color.aqua : Color.dim)
                    .frame(maxWidth:.infinity).frame(height:compact ? 52 : 61)
                    .background { if selected {
                        RoundedRectangle(cornerRadius:21,style:.continuous)
                            .fill(LinearGradient(colors:[.cyan.opacity(0.17),.blue.opacity(0.07)],startPoint:.top,endPoint:.bottom))
                    } }
                }.accessibilityAddTraits(selected ? .isSelected : [])
            }
            Button(action: openPrivacy) {
                VStack(spacing:5) {
                    Image(systemName:"hand.raised.fill")
                        .font(.system(size:compact ? 20 : 23,weight:.medium)).frame(height:25)
                    Text("Privacy").font(.rounded(compact ? 11 : 12,.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                }.foregroundStyle(Color.white)
                    .frame(maxWidth:.infinity).frame(height:compact ? 52 : 61)
            }.accessibilityLabel("Privacy Policy").accessibilityIdentifier("privacyPolicy")
        }.padding(5).glass(27,intensity:0.17).padding(.horizontal,16).padding(.top,compact ? 4 : 12).padding(.bottom,6)
    }
}

struct PageTitle: View {
    var name: String
    var caption: String
    var body: some View {
        VStack(alignment:.leading,spacing:4) {
            Text(name).font(.rounded(32,.bold))
            Text(caption).font(.rounded(15,.medium)).foregroundStyle(Color.dim).fixedSize(horizontal:false,vertical:true)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(.top,14).padding(.bottom,8)
    }
}
struct DetailBar: View {
    var title: String
    var close: () -> Void
    var body: some View {
        HStack {
            RoundButton(icon:"chevron.left",label:"Back",action:close)
            Spacer()
            Text(title).font(.rounded(19,.bold)).readable()
            Spacer()
            Color.clear.frame(width:44,height:44)
        }.padding(.horizontal,20).padding(.vertical,6)
    }
}

struct GameRoot: View {
    @ObservedObject var game: Game
    @State private var showPrivacy = false
    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 705
            ZStack {
                Sky(active:game.universe.active)
                if game.screen == .main {
                    VStack(spacing:0) {
                        Resources(game:game)
                        switch game.tab {
                        case .system: SystemScreen(game:game,compact:compact)
                        case .worlds: WorldsScreen(game:game)
                        case .explore: ExploreScreen(game:game)
                        case .goals: GoalsScreen(game:game)
                        }
                        NavigationBar(game:game,compact:compact,openPrivacy:{ showPrivacy = true })
                    }.transition(.opacity)
                } else {
                    DetailPage(game:game,compact:compact).transition(.opacity.combined(with:.move(edge:.trailing)))
                }
                if let text = game.toast {
                    VStack {
                        Text(text).font(.rounded(14,.bold)).multilineTextAlignment(.center)
                            .padding(.horizontal,18).padding(.vertical,13).background(.ultraThinMaterial,in:Capsule())
                            .overlay(Capsule().strokeBorder(.white.opacity(0.18))).padding(.horizontal,12)
                        Spacer()
                    }.padding(.top,66).allowsHitTesting(false)
                }
                if game.away > 0 {
                    Color.black.opacity(0.54).ignoresSafeArea()
                    VStack(spacing:16) {
                        Image(systemName:"moon.stars.fill").font(.system(size:42)).foregroundStyle(Color.aqua)
                        Text("Welcome back").font(.rounded(26,.bold))
                        Text("Your stars kept shining while you were away. Offline energy builds up for up to 8 hours.")
                            .foregroundStyle(Color.dim).font(.rounded(15)).multilineTextAlignment(.center)
                        HStack { Bolt(size:26); Text("+\(number(game.away))").font(.rounded(30,.bold)) }
                        ActionButton(text:"Continue") { game.away = 0 }
                    }.padding(24).glass(30).padding(24)
                }
            }.frame(width:geo.size.width,height:geo.size.height)
        }.foregroundStyle(.white).buttonStyle(PressStyle()).environment(\.locale,Locale(identifier:"en_US"))
            .preferredColorScheme(.dark)
            .fullScreenCover(isPresented:$showPrivacy) { BrowserScreen(mode:.policy) { showPrivacy = false } }
    }
}
