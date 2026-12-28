import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Verkleinert Fotos vor dem Hochladen. Ein Handyfoto hat schnell 12 Megapixel; hochgeladen
/// wird eine Fassung mit höchstens 2048 Pixeln Kantenlänge und ein Vorschaubild für das Raster.
public enum ImageScaler {
    public static let fullSize = 2048
    public static let thumbSize = 480

    public static func prepare(_ data: Data) -> PhotoUpload? {
        guard let full = jpeg(from: data, maxPixel: fullSize, quality: 0.8),
              let thumb = jpeg(from: data, maxPixel: thumbSize, quality: 0.7)
        else { return nil }
        return PhotoUpload(full: full, thumb: thumb)
    }

    /// Liest das Bild gleich in Zielgröße ein, ohne es vorher ganz zu entpacken,
    /// und dreht es dabei richtig herum.
    public static func jpeg(from data: Data, maxPixel: Int, quality: Double) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return encode(image, quality: quality)
    }

    public static func encode(_ image: CGImage, quality: Double) -> Data? {
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return output as Data
    }

    public static func pixelSize(of data: Data) -> (width: Int, height: Int)? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return (width, height)
    }
}
