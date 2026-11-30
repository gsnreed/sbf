import SwiftUI
import UIKit

/// Finds question images in the app bundle.
///
/// The JSON `image` field may be the name of an asset catalog image (`"frage_017"`, recommended for
/// vector images), a plain file name (`"frage_017.png"`) or a relative path.
/// If no such image exists, the low-resolution placeholder `<name>_vorlage` taken from the
/// official PDF is used until the real image has been added.
enum QuestionImageLoader {
    static let placeholderSuffix = "_vorlage"

    struct Result {
        let image: UIImage
        /// True when only the placeholder from the PDF was found.
        let isPlaceholder: Bool
    }

    static func image(named name: String, bundle: Bundle = .main) -> UIImage? {
        resolve(named: name, bundle: bundle)?.image
    }

    static func resolve(named name: String, bundle: Bundle = .main) -> Result? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let image = load(trimmed, bundle: bundle) {
            return Result(image: image, isPlaceholder: false)
        }
        let baseName = ((trimmed as NSString).lastPathComponent as NSString).deletingPathExtension
        if let image = load(baseName + placeholderSuffix, bundle: bundle) {
            return Result(image: image, isPlaceholder: true)
        }
        return nil
    }

    private static func load(_ trimmed: String, bundle: Bundle) -> UIImage? {
        if let image = UIImage(named: trimmed, in: bundle, with: nil) {
            return image
        }

        let fileName = (trimmed as NSString).lastPathComponent
        if let image = UIImage(named: fileName, in: bundle, with: nil) {
            return image
        }

        let baseName = (fileName as NSString).deletingPathExtension
        let fileExtension = (fileName as NSString).pathExtension
        let candidates: [URL?] = [
            bundle.url(forResource: baseName, withExtension: fileExtension.isEmpty ? nil : fileExtension),
            bundle.url(forResource: baseName, withExtension: fileExtension.isEmpty ? nil : fileExtension, subdirectory: "QuestionImages"),
        ]
        for case let url? in candidates {
            if let image = UIImage(contentsOfFile: url.path) {
                return image
            }
        }
        return nil
    }
}

/// Shows a question image scaled to the screen, or a small placeholder if the file is missing.
/// Tap the image to view it full screen with pinch-to-zoom.
struct QuestionImageView: View {
    let name: String
    @State private var showFullScreen = false

    var body: some View {
        if let resolved = QuestionImageLoader.resolve(named: name) {
            let uiImage = resolved.image
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: 280)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.cardBorder)
                )
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(7)
                        .background(.black.opacity(0.35), in: Circle())
                        .padding(8)
                }
                .overlay(alignment: .topLeading) {
                    if resolved.isPlaceholder {
                        // Low-resolution image from the PDF, shown until the redrawn image exists.
                        Text("Vorlage")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(.black.opacity(0.45), in: Capsule())
                            .padding(8)
                    }
                }
                .onTapGesture { showFullScreen = true }
                .accessibilityLabel("Abbildung zur Frage")
                .accessibilityHint("Doppeltippen zum Vergrößern")
                .accessibilityAddTraits(.isButton)
                .fullScreenCover(isPresented: $showFullScreen) {
                    ZoomableImageView(image: uiImage)
                }
        } else {
            HStack(spacing: 10) {
                Image(systemName: "photo")
                    .font(.title3)
                Text("Bild nicht verfügbar")
                    .font(.subheadline)
            }
            .foregroundStyle(Theme.secondaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Theme.cardBorder.opacity(0.35), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityLabel("Das Bild zu dieser Frage ist nicht verfügbar")
        }
    }
}

private struct ZoomableImageView: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @GestureState private var gestureScale: CGFloat = 1

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale * gestureScale)
                .gesture(
                    MagnifyGesture()
                        .updating($gestureScale) { value, state, _ in
                            state = value.magnification
                        }
                        .onEnded { value in
                            scale = min(max(scale * value.magnification, 1), 5)
                        }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring) { scale = scale > 1 ? 1 : 2.5 }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.2), in: Circle())
            }
            .padding(16)
            .accessibilityLabel("Bild schließen")
        }
    }
}
