import SwiftUI

/// An asynchronously-loaded, downscaled thumbnail for an image file.
///
/// Thumbnail generation runs on a detached task and returns PNG data, keeping
/// the potentially-expensive decode off the main actor.
struct AssetThumbnail: View {
    let path: String
    var size: CGFloat = 96

    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.medium)
                    .scaledToFit()
            } else {
                Image(systemName: "photo")
                    .font(.title)
                    .foregroundStyle(Palette.tertiaryText)
            }
        }
        .frame(width: size, height: size)
        .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
        .task(id: path) { await load() }
    }

    private func load() async {
        let target = Int(size * 2)
        let data = await Task.detached(priority: .utility) {
            AssetScanner.thumbnailData(path: path, maxPixel: target)
        }.value
        if let data { image = NSImage(data: data) }
    }
}
