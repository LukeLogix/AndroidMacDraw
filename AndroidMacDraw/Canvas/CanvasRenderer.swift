import MetalKit
import simd

/// Coordinates Metal rendering: layer textures, stroke rendering, and compositing.
class CanvasRenderer: NSObject, MTKViewDelegate {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    var canvasState: CanvasState?

    // Render pipelines
    private var strokePipeline: MTLRenderPipelineState!
    private var compositePipeline: MTLRenderPipelineState!
    private var clearPipeline: MTLComputePipelineState!

    // Shared resources
    private var quadVertexBuffer: MTLBuffer!
    private var samplerState: MTLSamplerState!

    // Canvas texture (composite result)
    private var compositeTexture: MTLTexture?
    private var canvasWidth: Int = 4096
    private var canvasHeight: Int = 4096

    // Vertex data for a full-screen quad
    struct QuadVertex {
        var position: SIMD2<Float>
        var texCoord: SIMD2<Float>
    }

    // Uniform data for transform
    struct Uniforms {
        var transform: simd_float4x4
        var color: SIMD4<Float>
        var brushSize: Float
        var opacity: Float
        var padding: SIMD2<Float>
    }

    init(device: MTLDevice, view: MTKView) {
        self.device = device
        self.commandQueue = device.makeCommandQueue()!
        super.init()

        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1.0)

        setupPipelines(view: view)
        setupQuadBuffer()
        setupSampler()
    }

    private func setupPipelines(view: MTKView) {
        // Try default compiled library first, then fall back to runtime compilation
        if let library = device.makeDefaultLibrary() {
            buildPipelines(from: library, pixelFormat: view.colorPixelFormat)
            return
        }

        // SPM bundles .metal as a resource — load from Bundle.module
        let bundle = Bundle.module
        if let url = bundle.url(forResource: "Shaders", withExtension: "metal"),
           let source = try? String(contentsOf: url) {
            let lib = try! device.makeLibrary(source: source, options: nil)
            buildPipelines(from: lib, pixelFormat: view.colorPixelFormat)
            return
        }

        // Last resort: try Bundle.main
        if let url = Bundle.main.url(forResource: "Shaders", withExtension: "metal"),
           let source = try? String(contentsOf: url) {
            let lib = try! device.makeLibrary(source: source, options: nil)
            buildPipelines(from: lib, pixelFormat: view.colorPixelFormat)
            return
        }

        fatalError("Cannot find Metal shader source")
    }

    private func buildPipelines(from library: MTLLibrary, pixelFormat: MTLPixelFormat) {
        // Stroke rendering pipeline (renders stroke geometry)
        let strokeDesc = MTLRenderPipelineDescriptor()
        strokeDesc.vertexFunction = library.makeFunction(name: "strokeVertex")
        strokeDesc.fragmentFunction = library.makeFunction(name: "strokeFragment")
        strokeDesc.colorAttachments[0].pixelFormat = .rgba8Unorm
        strokeDesc.colorAttachments[0].isBlendingEnabled = true
        strokeDesc.colorAttachments[0].rgbBlendOperation = .add
        strokeDesc.colorAttachments[0].alphaBlendOperation = .add
        strokeDesc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        strokeDesc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        strokeDesc.colorAttachments[0].sourceAlphaBlendFactor = .one
        strokeDesc.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        strokePipeline = try! device.makeRenderPipelineState(descriptor: strokeDesc)

        // Composite pipeline (blends layer textures to screen)
        let compositeDesc = MTLRenderPipelineDescriptor()
        compositeDesc.vertexFunction = library.makeFunction(name: "compositeVertex")
        compositeDesc.fragmentFunction = library.makeFunction(name: "compositeFragment")
        compositeDesc.colorAttachments[0].pixelFormat = pixelFormat
        compositeDesc.colorAttachments[0].isBlendingEnabled = true
        compositeDesc.colorAttachments[0].rgbBlendOperation = .add
        compositeDesc.colorAttachments[0].alphaBlendOperation = .add
        compositeDesc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        compositeDesc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        compositeDesc.colorAttachments[0].sourceAlphaBlendFactor = .one
        compositeDesc.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        compositePipeline = try! device.makeRenderPipelineState(descriptor: compositeDesc)

        // Clear compute pipeline
        if let clearFunc = library.makeFunction(name: "clearTexture") {
            clearPipeline = try! device.makeComputePipelineState(function: clearFunc)
        }
    }

    private func setupQuadBuffer() {
        let vertices: [QuadVertex] = [
            QuadVertex(position: SIMD2(-1, -1), texCoord: SIMD2(0, 1)),
            QuadVertex(position: SIMD2( 1, -1), texCoord: SIMD2(1, 1)),
            QuadVertex(position: SIMD2(-1,  1), texCoord: SIMD2(0, 0)),
            QuadVertex(position: SIMD2( 1,  1), texCoord: SIMD2(1, 0)),
        ]
        quadVertexBuffer = device.makeBuffer(
            bytes: vertices,
            length: MemoryLayout<QuadVertex>.stride * vertices.count,
            options: .storageModeShared
        )
    }

    private func setupSampler() {
        let desc = MTLSamplerDescriptor()
        desc.minFilter = .linear
        desc.magFilter = .linear
        desc.mipFilter = .notMipmapped
        desc.sAddressMode = .clampToZero
        desc.tAddressMode = .clampToZero
        samplerState = device.makeSamplerState(descriptor: desc)
    }

    // MARK: - Layer Texture Management

    func createLayerTexture() -> MTLTexture {
        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: canvasWidth,
            height: canvasHeight,
            mipmapped: false
        )
        desc.usage = [.renderTarget, .shaderRead, .shaderWrite]
        desc.storageMode = .private
        let texture = device.makeTexture(descriptor: desc)!

        // Clear to transparent
        if let commandBuffer = commandQueue.makeCommandBuffer() {
            clearTexture(texture, commandBuffer: commandBuffer)
            commandBuffer.commit()
            commandBuffer.waitUntilCompleted()
        }

        return texture
    }

    private func clearTexture(_ texture: MTLTexture, commandBuffer: MTLCommandBuffer) {
        guard let clearPipeline = clearPipeline,
              let encoder = commandBuffer.makeComputeCommandEncoder() else { return }

        encoder.setComputePipelineState(clearPipeline)
        encoder.setTexture(texture, index: 0)

        let threadgroupSize = MTLSize(width: 16, height: 16, depth: 1)
        let threadgroups = MTLSize(
            width: (texture.width + 15) / 16,
            height: (texture.height + 15) / 16,
            depth: 1
        )
        encoder.dispatchThreadgroups(threadgroups, threadsPerThreadgroup: threadgroupSize)
        encoder.endEncoding()
    }

    // MARK: - Stroke Rendering

    /// Render a stroke into a layer texture.
    func renderStroke(_ stroke: Stroke, into texture: MTLTexture, commandBuffer: MTLCommandBuffer, isEraser: Bool = false) {
        guard stroke.points.count >= 2 else { return }

        // Build triangle strip from stroke points
        var vertices: [StrokeVertex] = []
        let smoothedPoints = stroke.smoothedPoints()

        for i in 0..<smoothedPoints.count {
            let p = smoothedPoints[i]
            let width = stroke.widthAt(pressure: p.pressure) * 0.5

            // Compute perpendicular direction
            let tangent: CGPoint
            if i == 0 {
                tangent = smoothedPoints[1].position - p.position
            } else if i == smoothedPoints.count - 1 {
                tangent = p.position - smoothedPoints[i - 1].position
            } else {
                tangent = smoothedPoints[i + 1].position - smoothedPoints[i - 1].position
            }

            let len = sqrt(tangent.x * tangent.x + tangent.y * tangent.y)
            guard len > 0.001 else { continue }

            let perp = CGPoint(x: -tangent.y / len, y: tangent.x / len)

            let color = stroke.color
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            color.getRed(&r, green: &g, blue: &b, alpha: &a)

            let alpha = Float(stroke.opacity * p.pressure)

            // Two vertices per point (left and right of center line)
            vertices.append(StrokeVertex(
                position: SIMD2(Float(p.position.x + perp.x * width), Float(p.position.y + perp.y * width)),
                color: SIMD4(Float(r), Float(g), Float(b), alpha)
            ))
            vertices.append(StrokeVertex(
                position: SIMD2(Float(p.position.x - perp.x * width), Float(p.position.y - perp.y * width)),
                color: SIMD4(Float(r), Float(g), Float(b), alpha)
            ))
        }

        guard vertices.count >= 4 else { return }

        let vertexBuffer = device.makeBuffer(
            bytes: &vertices,
            length: MemoryLayout<StrokeVertex>.stride * vertices.count,
            options: .storageModeShared
        )!

        // Render pass to draw into layer texture
        let passDesc = MTLRenderPassDescriptor()
        passDesc.colorAttachments[0].texture = texture
        passDesc.colorAttachments[0].loadAction = .load
        passDesc.colorAttachments[0].storeAction = .store

        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: passDesc) else { return }
        encoder.setRenderPipelineState(strokePipeline)

        // Set up orthographic projection for canvas coordinates
        var uniforms = StrokeUniforms(
            projection: makeOrthographic(width: Float(canvasWidth), height: Float(canvasHeight)),
            isEraser: isEraser ? 1 : 0
        )
        encoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<StrokeUniforms>.size, index: 1)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<StrokeUniforms>.size, index: 0)

        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: vertices.count)
        encoder.endEncoding()
    }

    // MARK: - MTKViewDelegate

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        // Ensure layer textures exist
        ensureLayerTextures()
    }

    func draw(in view: MTKView) {
        guard let state = canvasState,
              let drawable = view.currentDrawable,
              let passDesc = view.currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer() else { return }

        ensureLayerTextures()

        // Render active stroke into current layer's texture
        if let activeStroke = state.activeStroke,
           let currentLayer = state.layerManager.currentLayer,
           let texture = currentLayer.texture {
            renderStroke(activeStroke, into: texture, commandBuffer: commandBuffer,
                        isEraser: state.currentBrush is EraserBrush)
        }

        // Composite all visible layers to screen
        let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: passDesc)!
        encoder.setRenderPipelineState(compositePipeline)

        // Transform: pan + zoom
        var transform = makeViewTransform(
            canvasWidth: Float(canvasWidth),
            canvasHeight: Float(canvasHeight),
            viewWidth: Float(view.drawableSize.width),
            viewHeight: Float(view.drawableSize.height),
            panX: Float(state.panOffset.x),
            panY: Float(state.panOffset.y),
            zoom: Float(state.zoomScale)
        )

        for layer in state.layerManager.layers where layer.isVisible {
            guard let texture = layer.texture else { continue }

            var opacity = layer.opacity
            encoder.setVertexBuffer(quadVertexBuffer, offset: 0, index: 0)
            encoder.setVertexBytes(&transform, length: MemoryLayout<simd_float4x4>.size, index: 1)
            encoder.setFragmentTexture(texture, index: 0)
            encoder.setFragmentSamplerState(samplerState, index: 0)
            encoder.setFragmentBytes(&opacity, length: MemoryLayout<Float>.size, index: 0)

            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        }

        // Render selection overlay if active
        if let selectionManager = (state.currentTool as? LassoTool)?.selectionManager,
           !selectionManager.selectionPath.isEmpty {
            // Selection rendering would go here (marching ants)
        }

        encoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    // MARK: - Helpers

    private func ensureLayerTextures() {
        guard let state = canvasState else { return }
        for layer in state.layerManager.layers {
            if layer.texture == nil {
                layer.texture = createLayerTexture()
            }
        }
    }

    private func makeOrthographic(width: Float, height: Float) -> simd_float4x4 {
        // Maps canvas coordinates (0..width, 0..height) to clip space (-1..1, -1..1)
        let sx = 2.0 / width
        let sy = 2.0 / height
        return simd_float4x4(columns: (
            SIMD4(sx, 0, 0, 0),
            SIMD4(0, -sy, 0, 0),  // Flip Y (canvas Y-down, Metal Y-up)
            SIMD4(0, 0, 1, 0),
            SIMD4(-1, 1, 0, 1)
        ))
    }

    private func makeViewTransform(canvasWidth: Float, canvasHeight: Float,
                                   viewWidth: Float, viewHeight: Float,
                                   panX: Float, panY: Float, zoom: Float) -> simd_float4x4 {
        // Scale canvas to fill view, then apply pan and zoom
        let scaleX = zoom * canvasWidth / viewWidth
        let scaleY = zoom * canvasHeight / viewHeight
        let offsetX = 2.0 * panX / viewWidth
        let offsetY = 2.0 * panY / viewHeight

        return simd_float4x4(columns: (
            SIMD4(scaleX, 0, 0, 0),
            SIMD4(0, scaleY, 0, 0),
            SIMD4(0, 0, 1, 0),
            SIMD4(offsetX, offsetY, 0, 1)
        ))
    }
}

// MARK: - Shader Data Structures

struct StrokeVertex {
    var position: SIMD2<Float>
    var color: SIMD4<Float>
}

struct StrokeUniforms {
    var projection: simd_float4x4
    var isEraser: Int32
}
