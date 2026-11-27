import CoreTransferable
import ImageIO
import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ItemPhoto: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .image) { file in
            guard let source = CGImageSourceCreateWithURL(file.file as CFURL, nil),
                  let image = thumbnail(from: source, maxPixels: 960),
                  let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.8) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return ItemPhoto(data: data)
        }
    }

    static func preview(_ data: Data, maxPixels: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = thumbnail(from: source, maxPixels: maxPixels) else { return nil }
        return UIImage(cgImage: image)
    }

    private static func thumbnail(from source: CGImageSource, maxPixels: Int) -> CGImage? {
        CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
            kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary)
    }
}

struct ItemThumbnail: View {
    let data: Data?

    var body: some View {
        if let data, let image = ItemPhoto.preview(data, maxPixels: 144) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)
        }
    }
}
