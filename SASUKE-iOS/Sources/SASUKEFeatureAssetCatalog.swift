import Foundation

/// Danh mục chỉ hiển thị metadata của các tệp .3105 trong repo.
/// Không giải mã, nạp, thực thi hoặc áp dụng payload lên ứng dụng/game khác.
enum SASUKEFeatureAssetCatalog {
    struct Asset: Identifiable {
        let id: String
        let title: String
        let fileName: String
        let byteCount: Int
        let sha: String
        let note: String
    }

    static let assets: [Asset] = [
        Asset(
            id: "aim-co",
            title: "AIM CỔ",
            fileName: "Aim Cổ.3105",
            byteCount: 47_653,
            sha: "a8f9decb05da81385ae2eb7ebbf966fc45989ad7",
            note: "Tệp metadata đã được ghi nhận trong repo SASUKE."
        ),
        Asset(
            id: "aim-lock",
            title: "AIMLOCK",
            fileName: "Aimlock.3105",
            byteCount: 47_620,
            sha: "38c35fe66c3635969f7b69d8b212bf4d90db55b8",
            note: "Nội dung trùng SHA với tệp AIMHEAD hiện tại."
        ),
        Asset(
            id: "aim-head",
            title: "AIMHEAD",
            fileName: "Aimlock.3105",
            byteCount: 47_620,
            sha: "38c35fe66c3635969f7b69d8b212bf4d90db55b8",
            note: "Cần thay bằng tệp riêng nếu AIMHEAD có dữ liệu khác."
        )
    ]

    static func asset(for featureKey: String) -> Asset? {
        assets.first { $0.id == featureKey }
    }

    static func summary(for featureKey: String) -> String {
        guard let asset = asset(for: featureKey) else {
            return "Chưa có metadata tệp."
        }
        return "Tệp: \(asset.fileName) • \(asset.byteCount.formatted()) bytes"
    }
}
