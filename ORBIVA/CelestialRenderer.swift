import SwiftUI
import MetalKit

struct Globe: Identifiable {
    var id: Int
    var center: CGPoint
    var radius: CGFloat
    var kind: WorldKind?
    var sun = 0
    var light = SIMD3<Float>(-0.8, -0.5, 0.62)
    var phase: Float = 0
    var stage = 0
    var extent: CGFloat { kind == nil ? 4 : kind == .aurelia ? 2.1 : 1.8 }
    var tint: SIMD3<Float> {
        switch kind {
        case .terra, .pelagos: return SIMD3(0.18,0.67,1)
        case .frost: return SIMD3(0.41,0.86,1)
        case .cinder: return SIMD3(1,0.36,0.12)
        case .aurelia: return SIMD3(1,0.68,0.36)
        case .shard: return SIMD3(0.71,0.28,1)
        default: return SIMD3(0.27,0.38,1)
        }
    }
}

private struct RenderParameters {
    var rect, body, light, tint: SIMD4<Float>
}

private final class PlanetPipeline {
    static let shared = PlanetPipeline()
    let device: MTLDevice
    let queue: MTLCommandQueue
    let pipeline: MTLRenderPipelineState
    let textureLoader: MTKTextureLoader
    var maps = [String:MTLTexture]()
    let start = CACurrentMediaTime()

    init() {
        let device = MTLCreateSystemDefaultDevice()!
        self.device = device
        queue = device.makeCommandQueue()!
        textureLoader = MTKTextureLoader(device:device)
        let url = Bundle.main.url(forResource: "OrbitShader", withExtension:"txt")!
        do {
            let library = try device.makeLibrary(source: String(contentsOf:url, encoding:.utf8),options:nil)
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = library.makeFunction(name:"orbitVertex")
            descriptor.fragmentFunction = library.makeFunction(name:"orbitFragment")
            let color = descriptor.colorAttachments[0]!
            color.pixelFormat = .bgra8Unorm
            color.isBlendingEnabled = true
            color.sourceRGBBlendFactor = .one
            color.sourceAlphaBlendFactor = .one
            color.destinationRGBBlendFactor = .oneMinusSourceAlpha
            color.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            pipeline = try device.makeRenderPipelineState(descriptor:descriptor)
        } catch { fatalError("Unable to compile orbital lighting: \(error)") }
    }

    func map(named name: String) -> MTLTexture? {
        if let texture = maps[name] { return texture }
        guard let url = Bundle.main.url(forResource: name, withExtension:"jpg") else { return nil }
        maps[name] = try? textureLoader.newTexture(URL:url,options:[.SRGB:false,.generateMipmaps:true])
        return maps[name]
    }

    func render(_ bodies: [Globe], in view: MTKView) {
        let size = view.bounds.size
        guard size.width > 0, size.height > 0, let pass = view.currentRenderPassDescriptor,
              let drawable = view.currentDrawable, let command = queue.makeCommandBuffer(),
              let encoder = command.makeRenderCommandEncoder(descriptor:pass) else { return }
        let t = Float(CACurrentMediaTime() - start)
        encoder.setRenderPipelineState(pipeline)
        for globe in bodies {
            guard let texture = map(named:globe.kind?.rawValue ?? "Sol") else { continue }
            let n = SIMD2<Float>(Float(size.width), Float(size.height))
            let center = SIMD2<Float>(Float(globe.center.x),Float(globe.center.y)) / n * 2 - 1
            let radius = Float(globe.radius)*2 / n
            let kind = Float(globe.kind?.index ?? (8+globe.sun))
            let spin = globe.phase + t * (globe.kind == nil ? 0.009 : 0.025)
            let tilt: Float = globe.kind == .aurelia ? 0.36 : (globe.kind == .azure ? -0.34 : 0.21)
            var params = RenderParameters(rect: SIMD4(center.x,-center.y,radius.x,radius.y),
                                          body: SIMD4(kind,spin,tilt,Float(globe.extent)),
                                          light: SIMD4(globe.light,Float(globe.stage)),tint: SIMD4(globe.tint,t))
            let stride = MemoryLayout<RenderParameters>.stride
            encoder.setVertexBytes(&params,length:stride,index:0)
            encoder.setFragmentBytes(&params,length:stride,index:0)
            encoder.setFragmentTexture(texture,index:0)
            encoder.drawPrimitives(type:.triangleStrip,vertexStart:0,vertexCount:4)
        }
        encoder.endEncoding()
        command.present(drawable)
        command.commit()
    }
}

private final class OrbitalView: MTKView {
    var globes: [Globe] = []
    override func draw(_ rect: CGRect) {
        PlanetPipeline.shared.render(globes,in:self)
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        isPaused = window == nil
    }
}

struct Orrery: UIViewRepresentable {
    let globes: [Globe]
    var fps = 30
    func makeUIView(context: Context) -> MTKView {
        let v = OrbitalView(frame:.zero,device:PlanetPipeline.shared.device)
        v.isOpaque = false
        v.backgroundColor = .clear
        v.layer.isOpaque = false
        v.clearColor = MTLClearColorMake(0,0,0,0)
        v.isUserInteractionEnabled = false
        v.preferredFramesPerSecond = fps
        v.globes = globes
        return v
    }
    func updateUIView(_ uiView: MTKView, context: Context) {
        (uiView as? OrbitalView)?.globes = globes
    }
    static func dismantleUIView(_ uiView: MTKView, coordinator: ()) { uiView.isPaused = true }
}

struct Portrait: View {
    var kind: WorldKind?
    var size: CGFloat
    var sun = 0
    var stage = 0
    var body: some View {
        let box = size * (kind == nil ? 4 : kind == .aurelia ? 2.1 : 1.7)
        Orrery(globes:[Globe(id:0,center:CGPoint(x:box/2,y:box/2),radius:size/2,kind:kind,sun:sun,stage:stage)],fps:size > 100 ? 30 : 12)
            .frame(width:box,height:box).frame(width:size,height:size).allowsHitTesting(false)
    }
}
