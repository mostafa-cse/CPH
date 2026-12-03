import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

@MainActor
public enum SnapshotExporter {
    public static func renderPNG<V: View>(view: V, scale: CGFloat = 2.0) -> Data {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        #if canImport(UIKit)
        return renderer.uiImage?.pngData() ?? Data()
        #elseif canImport(AppKit)
        guard let nsImage = renderer.nsImage,
              let tiff = nsImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            return Data()
        }
        return png
        #else
        return Data()
        #endif
    }
}
