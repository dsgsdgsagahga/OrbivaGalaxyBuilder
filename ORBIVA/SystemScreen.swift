import SwiftUI

struct SystemScreen: View {
    @ObservedObject var game: Game
    let compact: Bool
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:9) {
                Button { game.switchTab(.explore) } label: {
                    VStack(alignment:.leading,spacing:4) {
                        Text(game.system.galaxy).smallCaps(.aqua)
                        HStack(spacing:9) {
                            Text(game.system.name).font(.rounded(compact ? 27 : 32,.bold))
                            Image(systemName:"chevron.down").font(.system(size:14,weight:.bold)).foregroundStyle(Color.dim)
                        }
                    }
                }
                Spacer()
                if game.pad == nil {
                    RoundButton(icon:game.system.shield ? "checkmark.shield.fill" : "shield",
                                tint:game.system.shield ? .aqua : .white,label:"System defense") {
                        if game.system.shield { game.message("Shield armed for one impact") }
                        else { game.go(.star) }
                    }
                    RoundButton(icon:game.paused ? "play.fill" : "pause.fill",label:game.paused ? "Resume" : "Pause orbits") {
                        game.paused.toggle()
                        game.feedback()
                    }
                } else {
                    RoundButton(icon:"questionmark",label:"How to launch") { game.go(.guide) }
                }
            }.padding(.horizontal,22).padding(.top,compact ? 4 : 16)
            OrbitField(game:game,motion:game.motion)
            if let pad = game.pad {
                PadControls(game:game,pad:pad,compact:compact)
            } else {
                operations
            }
        }
    }

    @ViewBuilder private var operations: some View {
        VStack(spacing:compact ? 10 : 16) {
            if game.threat && game.flight == nil {
                Button { game.intercept() } label: {
                    HStack {
                        Image(systemName:"exclamationmark.triangle.fill")
                        Text("Intercept asteroid")
                        Spacer()
                        Text("\(Int(ceil(game.threatIn)))s").monospacedDigit()
                        Image(systemName:"scope")
                    }.font(.rounded(16,.bold)).foregroundStyle(Color.alert).padding(14).glass(17,tint:.alert,intensity:0.65)
                }
            } else {
                HStack(spacing:8) {
                    Circle().fill(game.paused ? Color.gold : Color.mintGlow).frame(width:6,height:6)
                        .shadow(color:game.paused ? .orange : .mint,radius:5)
                    Text(game.paused ? "Orbits paused" : game.flight != nil ? "In flight" : "\(game.system.worlds.count) / 4 planets")
                    Spacer()
                    Image(systemName:"arrow.down.to.line.compact").foregroundStyle(Color.aqua)
                    Text(String(format:"%.2f× gravity",game.system.gravity))
                }.foregroundStyle(Color.dim).font(.rounded(14,.medium)).padding(.horizontal,6)
            }
            HStack(spacing:12) {
                Button { game.go(.star) } label: {
                    HStack(spacing:10) {
                        Image(systemName:"sun.max.fill").font(.system(size:24)).foregroundStyle(Color.gold).shadow(color:.orange,radius:7)
                        VStack(alignment:.leading,spacing:2) {
                            Text("Star").font(.rounded(16,.bold))
                            Text("Level \(game.system.level)").font(.rounded(12)).foregroundStyle(Color.dim)
                        }
                        Image(systemName:"chevron.up.2").font(.system(size:11,weight:.bold)).foregroundStyle(Color.gold)
                    }.padding(.horizontal,14).frame(height:58).glass(20,tint:.gold,intensity:0.3)
                }
                let full = game.system.worlds.count >= 4
                ActionButton(text:full ? "Manage worlds" : "Form planet",symbol:full ? "globe.americas" : "plus",enabled:game.flight == nil,height:58) {
                    if full { game.switchTab(.worlds) }
                    else { game.go(.forge) }
                }
            }
        }.padding(.horizontal,20).padding(.bottom,compact ? 5 : 14)
    }
}

private struct PadControls: View {
    @ObservedObject var game: Game
    let pad: LaunchPad
    let compact: Bool
    var body: some View {
        let aiming = pad.stroke != nil
        let result = pad.trajectory(in:game.system)
        let empty = game.system.worlds.isEmpty
        let color: Color = result.outcome != .orbit ? .alert : result.crossing ? .gold : .aqua
        VStack(spacing:compact ? 7 : 12) {
            if aiming {
                Text(result.outcome == .impact ? "Star impact" : result.outcome == .escape ? "Escape velocity" : result.crossing ? "Orbits cross" : "Stable orbit")
                    .font(.rounded(compact ? 21 : 25,.bold)).foregroundStyle(color)
                Text("Power \(Int(result.power*100))%  ·  Release to launch").font(.rounded(15)).foregroundStyle(Color.dim)
            } else {
                Text("Launch \(pad.kind.rawValue)").font(.rounded(compact ? 21 : 25,.bold))
                Text(empty ? "Swipe the planet sideways to start an orbit." : "Drag to aim. Release to launch.")
                    .font(.rounded(15,.medium)).foregroundStyle(Color.dim).readable()
            }
            if !empty {
                HStack(spacing:6) {
                    Text("Orbit").font(.rounded(14)).foregroundStyle(Color.dim)
                    ForEach(0..<4) { i in
                        let r = Orbit.lanes[i]
                        let occupied = game.system.worlds.contains { abs($0.orbit.axis - r) < 18 && $0.id != pad.existing?.id }
                        Button { game.pad?.radius = r; game.feedback() } label: {
                            HStack(spacing:4) {
                                if occupied { Circle().fill(Color.gold).frame(width:5,height:5) }
                                Text("\(i+1)").font(.rounded(15,.bold))
                            }.frame(maxWidth:.infinity).frame(height:33)
                                .foregroundStyle(r == pad.radius ? Color.aqua : .dim)
                                .glass(13,tint:r == pad.radius ? .aqua : .dim,intensity:r == pad.radius ? 0.75 : 0.16)
                        }
                    }
                }
            }
            HStack(spacing:10) {
                if !empty || game.launchCost > 0 {
                    RoundButton(icon:"xmark",label:"Cancel launch") { game.pad = nil }
                }
                if empty {
                    ActionButton(text:"Auto-launch",symbol:"sparkles",height:compact ? 46 : 54) { game.launch(auto:true) }
                } else {
                    ActionButton(text:"Auto-launch",symbol:"sparkles",cost:game.launchCost > 0 ? game.launchCost : nil,secondary:true,height:compact ? 44 : 50) { game.launch(auto:true) }
                }
            }.padding(.top,compact ? 0 : 4)
        }.padding(.horizontal,22).padding(.bottom,compact ? 4 : 10)
    }
}

struct Projection {
    var size: CGSize
    var scale: Double {
        // Leave the full disk and its selection halo inside the Metal viewport.
        min(size.width / 418, max(0.1, (size.height - 65) / 388))
    }
    var center: CGPoint { CGPoint(x:size.width/2,y:size.height/2) }
    func project(_ p: Vector) -> CGPoint {
        CGPoint(x:center.x + p.x * scale * 0.91, y:center.y + p.y * scale)
    }
    func distance(_ a: CGPoint,_ b: CGPoint) -> CGFloat { hypot(a.x-b.x,a.y-b.y) }
    func track(_ orbit: Orbit) -> Path {
        var path = Path()
        for i in 0...128 {
            let p = project(orbit.point(at: Double(i)*Double.pi/64))
            if i == 0 { path.move(to:p) } else { path.addLine(to:p) }
        }
        path.closeSubpath()
        return path
    }
}

struct OrbitField: View {
    @ObservedObject var game: Game
    @ObservedObject var motion: Motion
    @State private var aiming = false
    var body: some View {
        GeometryReader { geo in
            let map = Projection(size:geo.size)
            let active = game.pad?.trajectory(in:game.system)
            ZStack {
                orbits(map,active)
                Orrery(globes:objects(map))
                    .allowsHitTesting(false)
                if let pad = game.pad, pad.stroke == nil {
                    let anchor = map.project(Vector(0,pad.radius))
                    HStack(spacing:4) {
                        ForEach(0..<3) { i in
                            Image(systemName:"chevron.right").font(.system(size:15,weight:.heavy))
                                .foregroundStyle(Color.aqua.opacity(0.52+0.20*Double(i)))
                        }
                    }.shadow(color:.cyan,radius:6)
                        .position(x:anchor.x+68+6*sin(3*motion.time),y:anchor.y)
                }
                if game.threat && game.pad == nil {
                    let p = map.project(game.meteor)
                    Image(systemName:"scope").font(.system(size:47,weight:.light)).foregroundStyle(Color.alert)
                        .position(p)
                }
                effects(map)
            }.contentShape(Rectangle()).gesture(control(map))
                .accessibilityElement(children:.ignore).accessibilityLabel("Orbital system")
                .accessibilityHint("Tap the star to harvest energy or a planet to manage it.")
                .accessibilityAction { if game.pad != nil { game.launch(auto:true) } else { game.collect() } }
        }
    }

    func control(_ map: Projection) -> some Gesture {
        DragGesture(minimumDistance:0,coordinateSpace:.local).onChanged { value in
            if let pad = game.pad {
                let anchor = map.project(Vector(0,pad.radius))
                if map.distance(anchor,value.startLocation) < max(45,pad.kind.size*map.scale*2) { aiming = true }
                let vector = Vector(value.translation.width,value.translation.height)
                if aiming { game.pad?.stroke = vector.length > 10 ? vector : nil }
            }
        }.onEnded { value in
            defer { aiming = false }
            if aiming {
                if game.pad?.stroke != nil { game.launch() }
                return
            }
            guard map.distance(value.startLocation,value.location) < 14 else { return }
            if game.threat, game.pad == nil, map.distance(map.project(game.meteor),value.location) < 39 {
                game.intercept(); return
            }
            if map.distance(map.center,value.location) < max(game.system.starRadius*map.scale,35) {
                game.collect(); return
            }
            if game.pad == nil,game.flight == nil {
                let nearest = game.system.worlds.map { ($0.id,map.distance(map.project($0.orbit.position()),value.location)) }.min { $0.1 < $1.1 }
                if let nearest, nearest.1 < 32 { game.go(.world(nearest.0)) }
            }
        }
    }

    func objects(_ map: Projection) -> [Globe] {
        let sys = game.system
        var bodies = [Globe(id:0,center:map.center,radius:sys.starRadius*map.scale,kind:nil,sun:sys.id)]
        for (i,w) in sys.worlds.enumerated() where game.pad?.existing?.id != w.id {
            let p = w.orbit.position()/w.orbit.position().length
            let light = SIMD3<Float>(Float(-p.x),Float(-p.y),0.66)
            bodies.append(Globe(id:i+1,center:map.project(w.orbit.position()),radius:w.kind.size*map.scale,kind:w.kind,light:light,phase:Float(i)*0.13,stage:w.stage))
        }
        if let pad = game.pad {
            bodies.append(Globe(id:6,center:map.project(Vector(0,pad.radius)),radius:max(18,pad.kind.size*1.22*map.scale),kind:pad.kind))
        }
        if let flight = game.flight {
            bodies.append(Globe(id:7,center:map.project(flight.position(motion.time)),radius:flight.kind.size*map.scale,kind:flight.kind))
        }
        return bodies
    }

    func orbits(_ map: Projection,_ plan: Launch?) -> some View {
        Canvas { context,size in
            let sys = game.system
            let time = motion.time
            // Orbit markers and a dust belt are drawn below the opaque surfaces.
            if game.universe.guides {
                for (i,r) in Orbit.lanes.enumerated() {
                    let path = map.track(.circle(r))
                    context.stroke(path,with:.color(Color.blueEdge.opacity(0.19)),style:StrokeStyle(lineWidth:0.8,dash:[3,5]))
                    let angle = Double(i)*2.12 + time*0.04
                    let p = map.project(Vector(cos(angle),sin(angle))*r)
                    context.fill(Path(ellipseIn:CGRect(x:p.x-1.6,y:p.y-1.6,width:3.2,height:3.2)),with:.color(.white.opacity(0.7)))
                }
            }
            for i in 0..<350 {
                let f = Double(i)
                let angle = f * 2.396 + time*0.019
                let r = 174 + sin(f*982.1)*cos(f*678.54)*11
                let p = map.project(Vector(cos(angle),sin(angle))*r)
                let s = 0.35 + pow(abs(cos(f*104.5)),8)*1.25
                context.fill(Path(ellipseIn:CGRect(x:p.x,y:p.y,width:s,height:s)),with:.color(.blueEdge.opacity(0.18+0.34*abs(sin(f)))))
            }
            for w in sys.worlds where w.id != game.pad?.existing?.id {
                let path = map.track(w.orbit)
                context.stroke(path,with:.color(.blueEdge.opacity(0.44)),lineWidth:0.85)
                for i in 1...40 {
                    let step = 0.035 / abs(w.orbit.angularVelocity)
                    var tail = Path()
                    tail.move(to:map.project(w.orbit.position(after:-Double(i-1)*step)))
                    tail.addLine(to:map.project(w.orbit.position(after:-Double(i)*step)))
                    context.stroke(tail,with:.color(Color.aqua.opacity(0.8*(1-Double(i)/41))),lineWidth:1.55)
                }
            }
            if let pad = game.pad, let plan {
                let accent: Color = plan.outcome != .orbit ? .alert : plan.crossing ? .gold : .aqua
                var path = Path()
                path.addLines(plan.path.map(map.project))
                context.stroke(path,with:.color(accent.opacity(0.12)),lineWidth:5)
                context.stroke(path,with:.color(accent.opacity(0.95)),style:StrokeStyle(lineWidth:1.8,lineCap:.round,dash:[2.5,6.5],dashPhase:-time*14))
                let origin = map.project(Vector(0,pad.radius))
                let r = max(24,pad.kind.size*map.scale*1.22+7)+2*sin(time*3)
                context.stroke(Path(ellipseIn:CGRect(x:origin.x-r,y:origin.y-r,width:r*2,height:r*2)),with:.color(accent.opacity(0.77)),lineWidth:1.25)
                if let stroke = pad.stroke {
                    var arrow = Path()
                    let end = CGPoint(x:origin.x+stroke.x,y:origin.y+stroke.y)
                    arrow.move(to:origin); arrow.addLine(to:end)
                    context.stroke(arrow,with:.color(accent),style:StrokeStyle(lineWidth:2,lineCap:.round))
                    context.fill(Path(ellipseIn:CGRect(x:end.x-5,y:end.y-5,width:10,height:10)),with:.color(.white))
                }
            }
            if sys.shield {
                let p = map.track(.circle(54))
                context.stroke(p,with:.color(.aqua.opacity(0.7)),lineWidth:1)
                context.stroke(p,with:.color(.aqua.opacity(0.09)),lineWidth:7)
            }
        }.allowsHitTesting(false)
    }

    func effects(_ map: Projection) -> some View {
        Canvas { context,_ in
            if game.threat && game.pad == nil {
                let p = map.project(game.meteor)
                let tail = Vector(0.76,-0.65)
                let time = motion.time
                for i in 0..<62 {
                    let k = Double(i)
                    let length = (k*4.41+time*56).truncatingRemainder(dividingBy:66)
                    let side = sin(k*71.05)*(5.7+length/12)
                    let q = tail*length + tail.perpendicular*side
                    var streak = Path()
                    streak.move(to:CGPoint(x:p.x+q.x,y:p.y+q.y))
                    streak.addLine(to:CGPoint(x:p.x+q.x+5*tail.x,y:p.y+q.y+5*tail.y))
                    context.stroke(streak,with:.color((i%3 == 0 ? Color.gold : Color.alert).opacity(1-length/66)),lineWidth:i%4 == 0 ? 1.5 : 0.6)
                }
                let plume = Path(ellipseIn:CGRect(x:p.x-30,y:p.y-30,width:60,height:60))
                context.fill(plume,with:.radialGradient(Gradient(colors:[.white,.orange,.red.opacity(0.4),.clear]),center:p,startRadius:4,endRadius:30))
                var rock = Path()
                for i in 0..<15 {
                    let a = Double(i)*Double.pi*2/15+time
                    let r = 9+1.6*sin(Double(i)*33)
                    let q = CGPoint(x:p.x+cos(a)*r,y:p.y+sin(a)*r)
                    if i == 0 { rock.move(to:q) } else { rock.addLine(to:q) }
                }
                rock.closeSubpath()
                context.fill(rock,with:.linearGradient(Gradient(colors:[.white,.gold,.orange,.brown,.black]),startPoint:CGPoint(x:p.x-6,y:p.y+6),endPoint:CGPoint(x:p.x+5,y:p.y-6)))
                context.stroke(rock,with:.color(.gold),lineWidth:1.2)
            }
            for burst in game.bursts {
                let age = motion.time - burst.start
                let center = map.project(burst.position)
                let color = burst.good ? Color.aqua : .orange
                if !burst.good {
                    let r = 28+age*91
                    let front = Path(ellipseIn:CGRect(x:center.x-r,y:center.y-r,width:r*2,height:r*2))
                    context.fill(front,with:.radialGradient(Gradient(colors:[.white.opacity(max(0,1-age*1.9)),.orange.opacity(max(0,0.82-age)),.clear]),center:center,startRadius:0,endRadius:r))
                    context.stroke(front,with:.color(.orange.opacity(max(0,0.9-age))),lineWidth:1.7)
                }
                for i in 0..<48 {
                    let angle = Double(i)*2.4
                    let r = 9+age*(43+abs(cos(Double(i)*57))*84)
                    let p = CGPoint(x:center.x+cos(angle)*r,y:center.y+sin(angle)*r)
                    context.fill(Path(ellipseIn:CGRect(x:p.x,y:p.y,width:2,height:2)),with:.color(color.opacity(max(0,1-age))))
                }
            }
        }.allowsHitTesting(false)
    }
}
