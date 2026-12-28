import CoreGraphics
import Foundation

/// Zeichnet einfache Landschaften als Beispielfotos für den Demo-Modus,
/// damit die App ohne Server und ohne fremde Bilder etwas zu zeigen hat.
public enum DemoArt {
    public static func photo(seed: Int, width: Int = 1200, height: Int = 900) -> PhotoUpload? {
        guard let image = landscape(seed: seed, width: width, height: height),
              let data = ImageScaler.encode(image, quality: 0.85)
        else { return nil }
        return ImageScaler.prepare(data)
    }

    static func landscape(seed: Int, width: Int, height: Int) -> CGImage? {
        let space = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        let w = CGFloat(width), h = CGFloat(height)
        let skies: [(top: [CGFloat], bottom: [CGFloat])] = [
            ([0.36, 0.60, 0.86], [0.98, 0.86, 0.70]),
            ([0.95, 0.55, 0.40], [0.99, 0.84, 0.60]),
            ([0.20, 0.25, 0.48], [0.90, 0.56, 0.52]),
            ([0.52, 0.78, 0.90], [0.93, 0.96, 0.90]),
            ([0.62, 0.50, 0.72], [0.98, 0.80, 0.74]),
        ]
        let sky = skies[abs(seed) % skies.count]
        let colors = [CGColor(red: sky.top[0], green: sky.top[1], blue: sky.top[2], alpha: 1),
                      CGColor(red: sky.bottom[0], green: sky.bottom[1], blue: sky.bottom[2], alpha: 1)] as CFArray
        if let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) {
            context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: h), end: CGPoint(x: 0, y: h * 0.25), options: [.drawsAfterEndLocation])
        }
        // Sonne
        let sunX = w * (0.2 + 0.6 * CGFloat((abs(seed) * 37) % 100) / 100)
        let sunY = h * (0.55 + 0.25 * CGFloat((abs(seed) * 53) % 100) / 100)
        let sunR = w * 0.07
        context.setFillColor(CGColor(red: 1, green: 0.96, blue: 0.82, alpha: 0.95))
        context.fillEllipse(in: CGRect(x: sunX - sunR, y: sunY - sunR, width: sunR * 2, height: sunR * 2))
        // Drei Hügelketten, von hinten nach vorn dunkler
        let greens: [[CGFloat]] = [[0.55, 0.68, 0.56], [0.36, 0.54, 0.42], [0.22, 0.38, 0.30]]
        for (layer, green) in greens.enumerated() {
            let base = h * (0.42 - 0.12 * CGFloat(layer))
            let amplitude = h * (0.07 + 0.02 * CGFloat(layer))
            let phase = CGFloat((abs(seed) + 1) * (layer + 3)) * 0.7
            context.beginPath()
            context.move(to: CGPoint(x: 0, y: 0))
            var x: CGFloat = 0
            while x <= w {
                let t = x / w * .pi * 2
                let y = base + amplitude * sin(t * (1.2 + CGFloat(layer) * 0.5) + phase) + amplitude * 0.4 * sin(t * 3.1 + phase * 1.7)
                context.addLine(to: CGPoint(x: x, y: y))
                x += 8
            }
            context.addLine(to: CGPoint(x: w, y: 0))
            context.closePath()
            context.setFillColor(CGColor(red: green[0], green: green[1], blue: green[2], alpha: 1))
            context.fillPath()
        }
        return context.makeImage()
    }
}
