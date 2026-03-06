import Foundation
import AppKit
import Metal

/// Handles saving and loading .amdraw project files and PNG export.
///
/// .amdraw format (ZIP archive):
///   project.json          — metadata (canvas size, layer list, tool settings)
///   layers/
///     layer_0.png         — layer 0 pixel data
///     layer_1.png         — layer 1
///   thumbnails/
///     preview.png         — thumbnail
class DocumentManager {
    static let shared = DocumentManager()

    // MARK: - Save

    func save(canvasState: CanvasState, to url: URL) {
        // Create temporary directory for the archive contents
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        do {
            try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
            let layersDir = tempDir.appendingPathComponent("layers")
            try FileManager.default.createDirectory(at: layersDir, withIntermediateDirectories: true)
            let thumbDir = tempDir.appendingPathComponent("thumbnails")
            try FileManager.default.createDirectory(at: thumbDir, withIntermediateDirectories: true)

            // Save project metadata
            var layerInfos: [[String: Any]] = []
            for (index, layer) in canvasState.layerManager.layers.enumerated() {
                let info: [String: Any] = [
                    "id": layer.id.uuidString,
                    "name": layer.name,
                    "visible": layer.isVisible,
                    "opacity": layer.opacity,
                ]
                layerInfos.append(info)

                // Save layer texture as PNG
                if let texture = layer.texture,
                   let image = textureToImage(texture) {
                    let pngData = image.tiffRepresentation.flatMap {
                        NSBitmapImageRep(data: $0)?.representation(using: .png, properties: [:])
                    }
                    let layerFile = layersDir.appendingPathComponent("layer_\(index).png")
                    try pngData?.write(to: layerFile)
                }
            }

            let project: [String: Any] = [
                "version": 1,
                "canvasWidth": canvasState.canvasWidth,
                "canvasHeight": canvasState.canvasHeight,
                "layers": layerInfos,
                "currentLayerIndex": canvasState.layerManager.currentLayerIndex,
            ]

            let jsonData = try JSONSerialization.data(withJSONObject: project, options: .prettyPrinted)
            try jsonData.write(to: tempDir.appendingPathComponent("project.json"))

            // Create ZIP archive
            // Use NSFileCoordinator/Process to create zip
            let zipProcess = Process()
            zipProcess.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
            zipProcess.arguments = ["-r", url.path, "."]
            zipProcess.currentDirectoryURL = tempDir
            try zipProcess.run()
            zipProcess.waitUntilExit()

            // Cleanup temp
            try? FileManager.default.removeItem(at: tempDir)

            NSLog("Document saved to \(url.path)")
        } catch {
            NSLog("Save error: \(error)")
        }
    }

    // MARK: - Export PNG

    func exportPNG(canvasState: CanvasState, to url: URL) {
        // Composite all visible layers into one image
        let width = canvasState.canvasWidth
        let height = canvasState.canvasHeight

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return }

        // White background
        context.setFillColor(NSColor.white.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))

        // Draw each visible layer
        for layer in canvasState.layerManager.layers where layer.isVisible {
            guard let texture = layer.texture,
                  let image = textureToImage(texture),
                  let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }

            context.setAlpha(CGFloat(layer.opacity))
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        }

        guard let compositeImage = context.makeImage() else { return }
        let bitmapRep = NSBitmapImageRep(cgImage: compositeImage)
        guard let pngData = bitmapRep.representation(using: .png, properties: [:]) else { return }

        do {
            try pngData.write(to: url)
            NSLog("PNG exported to \(url.path)")
        } catch {
            NSLog("Export error: \(error)")
        }
    }

    // MARK: - Load

    func load(from url: URL) -> CanvasState? {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        do {
            try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

            // Unzip
            let unzipProcess = Process()
            unzipProcess.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
            unzipProcess.arguments = [url.path, "-d", tempDir.path]
            try unzipProcess.run()
            unzipProcess.waitUntilExit()

            // Read project.json
            let jsonURL = tempDir.appendingPathComponent("project.json")
            let jsonData = try Data(contentsOf: jsonURL)
            guard let project = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
                  let layerInfos = project["layers"] as? [[String: Any]] else { return nil }

            let state = CanvasState()
            state.canvasWidth = project["canvasWidth"] as? Int ?? 4096
            state.canvasHeight = project["canvasHeight"] as? Int ?? 4096

            // Clear default layer
            while state.layerManager.layers.count > 0 {
                state.layerManager.removeLayer(at: 0)
            }

            // Reconstruct layers
            for (index, info) in layerInfos.enumerated() {
                let name = info["name"] as? String ?? "Layer \(index + 1)"
                state.layerManager.addLayer(name: name)

                if let layer = state.layerManager.layers.last {
                    layer.isVisible = info["visible"] as? Bool ?? true
                    layer.opacity = info["opacity"] as? Float ?? 1.0

                    // Load layer PNG
                    let pngURL = tempDir.appendingPathComponent("layers/layer_\(index).png")
                    if let _ = try? Data(contentsOf: pngURL) {
                        // TODO: Load image data into Metal texture
                    }
                }
            }

            if let currentIndex = project["currentLayerIndex"] as? Int {
                state.layerManager.selectLayer(at: currentIndex)
            }

            // Cleanup temp
            try? FileManager.default.removeItem(at: tempDir)

            return state
        } catch {
            NSLog("Load error: \(error)")
            try? FileManager.default.removeItem(at: tempDir)
            return nil
        }
    }

    // MARK: - Helpers

    private func textureToImage(_ texture: MTLTexture) -> NSImage? {
        let width = texture.width
        let height = texture.height
        let bytesPerRow = width * 4

        var pixelData = [UInt8](repeating: 0, count: bytesPerRow * height)
        texture.getBytes(&pixelData, bytesPerRow: bytesPerRow,
                        from: MTLRegion(origin: MTLOrigin(x: 0, y: 0, z: 0),
                                       size: MTLSize(width: width, height: height, depth: 1)),
                        mipmapLevel: 0)

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        guard let cgImage = context.makeImage() else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: width, height: height))
    }
}
