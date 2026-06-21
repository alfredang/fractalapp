import Foundation
import MetalKit
import simd

/// Uniform block handed to the fragment shader. Field order and types must
/// match `struct Uniforms` in `Fractals.metal`.
struct Uniforms {
    var center: SIMD2<Float>
    var seed: SIMD2<Float>
    var scale: Float
    var aspect: Float
    var maxIter: UInt32
    var type: Int32
    var palette: Int32
    var colorShift: Float
    var colorDensity: Float
    var interior: Float
    var growth: Float
}

/// Owns the Metal device, pipeline, and the live render of a `FractalParameters`
/// value into an `MTKView`. Also renders off-screen at arbitrary resolution so
/// the result can be exported as a `UIImage`.
final class FractalRenderer: NSObject, MTKViewDelegate {
    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState

    /// Current image description. Mutated on the main thread by the SwiftUI view.
    var parameters = FractalParameters()
    /// When non-nil, the live render is capped at this many escape iterations so the
    /// fractal can be *animated into existence* (the formation simulation). `nil`
    /// renders the full image at `parameters.iterations`.
    var revealIterationCap: Int?
    /// Transient multiplier on `scale` used for the formation's cinematic zoom-in
    /// (starts > 1 = zoomed out, eases to 1 = the user's framing). 1.0 = no effect.
    var formationScaleMultiplier: Double = 1.0
    /// Transient radial reveal for the formation (0 = seed dot, 1 = full frame).
    var formationGrowth: Double = 1.0
    /// Logical drawable size in points (used to compute aspect ratio).
    private var aspect: Float = 1.0

    init?(pixelFormat: MTLPixelFormat = .bgra8Unorm) {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary() else { return nil }
        self.device = device
        self.queue = queue

        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = library.makeFunction(name: "fractal_vertex")
        desc.fragmentFunction = library.makeFunction(name: "fractal_fragment")
        desc.colorAttachments[0].pixelFormat = pixelFormat
        guard let pipeline = try? device.makeRenderPipelineState(descriptor: desc) else { return nil }
        self.pipeline = pipeline
        super.init()
    }

    private func uniforms(aspect: Float) -> Uniforms {
        let p = parameters
        // Effective iteration budget. During the formation animation the cap rises
        // from 1 toward the full target, so each frame is a real GPU computation of a
        // progressively more-detailed fractal — never a faded copy of the final image.
        let target = max(20, p.iterations)
        let effectiveIter = revealIterationCap.map { max(1, min($0, target)) } ?? target
        return Uniforms(
            center: SIMD2(Float(p.centerX), Float(p.centerY)),
            seed: SIMD2(Float(p.seedX), Float(p.seedY)),
            scale: Float(p.scale * formationScaleMultiplier),
            aspect: aspect,
            maxIter: UInt32(effectiveIter),
            type: p.type.rawValue,
            palette: p.palette.rawValue,
            colorShift: Float(p.colorShift),
            colorDensity: Float(max(0.05, p.colorDensity)),
            interior: Float(p.interior),
            growth: Float(formationGrowth.clamped(to: 0...1)))
    }

    private func encode(into encoder: MTLRenderCommandEncoder, aspect: Float) {
        var u = uniforms(aspect: aspect)
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&u, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
    }

    // MARK: MTKViewDelegate

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        aspect = size.height > 0 ? Float(size.width / size.height) : 1.0
    }

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let pass = view.currentRenderPassDescriptor,
              let buffer = queue.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        let a = view.drawableSize.height > 0
            ? Float(view.drawableSize.width / view.drawableSize.height) : aspect
        encode(into: encoder, aspect: a)
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }

    // MARK: Off-screen export

    /// Render the current parameters at `pixelSize` and return a CGImage. Always
    /// rendered at full detail, even if a formation animation is mid-flight.
    func renderImage(width: Int, height: Int) -> CGImage? {
        let savedCap = revealIterationCap
        let savedMul = formationScaleMultiplier
        let savedGrowth = formationGrowth
        revealIterationCap = nil
        formationScaleMultiplier = 1.0
        formationGrowth = 1.0
        defer {
            revealIterationCap = savedCap
            formationScaleMultiplier = savedMul
            formationGrowth = savedGrowth
        }
        let texDesc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
        texDesc.usage = [.renderTarget, .shaderRead]
        texDesc.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: texDesc) else { return nil }

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 1)

        guard let buffer = queue.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return nil }
        encode(into: encoder, aspect: Float(width) / Float(height))
        encoder.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()

        // Copy BGRA pixels out and build a CGImage (swizzle to RGBA).
        let rowBytes = width * 4
        var raw = [UInt8](repeating: 0, count: rowBytes * height)
        raw.withUnsafeMutableBytes {
            texture.getBytes($0.baseAddress!, bytesPerRow: rowBytes,
                             from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        }
        for i in stride(from: 0, to: raw.count, by: 4) {
            raw.swapAt(i, i + 2)   // BGRA → RGBA
        }
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(raw) as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                       bytesPerRow: rowBytes, space: cs,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false,
                       intent: .defaultIntent)
    }
}
