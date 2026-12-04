import AppKit
import SwiftUI

@MainActor
enum WidgetCardImageRenderer {
    /// Reject empty, tiny, or nearly blank snapshots so widgets can keep the last good frame.
    static func isUsablePNG(_ data: Data?) -> Bool {
        guard let data, data.count >= 800 else { return false }
        guard data.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) else { return false }
        guard let image = NSImage(data: data), image.size.width >= 8, image.size.height >= 8 else { return false }
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let pixels = rep.bitmapData else { return true }
        let width = rep.pixelsWide
        let height = rep.pixelsHigh
        let spp = rep.samplesPerPixel
        guard width > 0, height > 0, spp >= 3 else { return true }
        var samples = 0
        var nearPaper = 0
        var nearInk = 0
        let stepX = max(1, width / 24)
        let stepY = max(1, height / 24)
        let rowBytes = rep.bytesPerRow
        for y in stride(from: 0, to: height, by: stepY) {
            let row = pixels.advanced(by: y * rowBytes)
            for x in stride(from: 0, to: width, by: stepX) {
                let px = row.advanced(by: x * spp)
                let r = Int(px[0]), g = Int(px[1]), b = Int(px[2])
                let a = spp >= 4 ? Int(px[3]) : 255
                if a < 16 { continue }
                samples += 1
                let bright = (r + g + b) / 3
                if r >= 245 && g >= 245 && b >= 245 { nearPaper += 1 }
                else if r <= 28 && g <= 28 && b <= 28 { nearInk += 1 }
                else if bright <= 48 { nearInk += 1 }
            }
        }
        guard samples > 0 else { return false }
        // A successful card always has some non-paper ink or colored chrome.
        if Double(nearPaper) / Double(samples) > 0.985 { return false }
        if Double(nearInk) / Double(samples) > 0.985 { return false }
        return true
    }

    static func png<V: View>(_ view: V, size: CGSize, dark: Bool = false) -> Data? {
        // Avoid pure white paper: desktop widgets turn that into a blank board
        // when macOS composites the snapshot under other windows.
        let surface = dark
            ? Color(nsColor: .windowBackgroundColor)
            : Color(red: 0.94, green: 0.95, blue: 0.97)
        let content = view
            .frame(width: size.width, height: size.height)
            .background(surface)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.widgetRendering, true)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        guard let cgImage = renderer.cgImage else { return nil }
        let rep = NSBitmapImageRep(cgImage: cgImage)
        guard let data = rep.representation(using: .png, properties: [:]),
              isUsablePNG(data) else { return nil }
        return data
    }
}
