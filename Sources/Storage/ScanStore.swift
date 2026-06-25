import CoreGraphics
import Foundation
import UIKit

/// File storage for scan images on disk. Layout (see docs/data-collection.md):
///
///   <AppSupport>/Datasets/<scanId>/
///     front.jpg  back.jpg
///     crops/corner_tl.jpg ... edge_top.jpg ... surface.jpg
///
/// Metadata lives in SwiftData (ScanRecord); this handles the pixels.
enum ScanStore {

    static var baseURL: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("Datasets", isDirectory: true)
    }

    static func folder(for id: UUID) -> URL {
        baseURL.appendingPathComponent(id.uuidString, isDirectory: true)
    }

    /// Persist rectified front/back images plus per-pillar crops for the dataset.
    @discardableResult
    static func save(id: UUID, front: CGImage, back: CGImage?) throws -> URL {
        let dir = folder(for: id)
        let crops = dir.appendingPathComponent("crops", isDirectory: true)
        try FileManager.default.createDirectory(at: crops, withIntermediateDirectories: true)

        try writeJPEG(front, to: dir.appendingPathComponent("front.jpg"))
        if let back {
            try writeJPEG(back, to: dir.appendingPathComponent("back.jpg"))
        }

        // Per-pillar crops from the canonical front image (seeds Phase 3 ML data).
        for (name, image) in CropExtractor.crops(from: front) {
            try writeJPEG(image, to: crops.appendingPathComponent("\(name).jpg"))
        }
        return dir
    }

    static func loadUIImage(id: UUID, named name: String) -> UIImage? {
        let url = folder(for: id).appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func delete(id: UUID) {
        try? FileManager.default.removeItem(at: folder(for: id))
    }

    private static func writeJPEG(_ image: CGImage, to url: URL, quality: CGFloat = 0.9) throws {
        guard let data = UIImage(cgImage: image).jpegData(compressionQuality: quality) else {
            throw StoreError.encodingFailed
        }
        try data.write(to: url, options: .atomic)
    }

    enum StoreError: Error { case encodingFailed }
}
