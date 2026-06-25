import CoreGraphics

/// Cuts fixed per-pillar crops from a rectified canonical card image
/// (CardDetector.canonicalSize, 750×1050). These feed the Phase 3 ML models.
/// CGImage cropping uses a top-left origin coordinate space.
enum CropExtractor {

    /// Returns named crops: four corners, four edges, and the full surface.
    static func crops(from canonical: CGImage) -> [(name: String, image: CGImage)] {
        let W = CGFloat(canonical.width)
        let H = CGFloat(canonical.height)
        let corner = min(W, H) * 0.22          // square corner patch
        let strip = min(W, H) * 0.12           // edge strip thickness

        let rects: [(String, CGRect)] = [
            ("corner_tl", CGRect(x: 0,            y: 0,            width: corner, height: corner)),
            ("corner_tr", CGRect(x: W - corner,   y: 0,            width: corner, height: corner)),
            ("corner_bl", CGRect(x: 0,            y: H - corner,   width: corner, height: corner)),
            ("corner_br", CGRect(x: W - corner,   y: H - corner,   width: corner, height: corner)),
            ("edge_top",    CGRect(x: 0,          y: 0,            width: W,      height: strip)),
            ("edge_bottom", CGRect(x: 0,          y: H - strip,    width: W,      height: strip)),
            ("edge_left",   CGRect(x: 0,          y: 0,            width: strip,  height: H)),
            ("edge_right",  CGRect(x: W - strip,  y: 0,            width: strip,  height: H)),
            ("surface",     CGRect(x: 0,          y: 0,            width: W,      height: H)),
        ]

        return rects.compactMap { name, rect in
            canonical.cropping(to: rect.integral).map { (name, $0) }
        }
    }
}
