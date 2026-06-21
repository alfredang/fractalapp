import UIKit
import Photos

/// Saves a `UIImage` to the user's photo library, requesting add-only access.
/// Uses the modern `PHPhotoLibrary` API so only the "Add Photos" permission
/// (`NSPhotoLibraryAddUsageDescription`) is needed.
enum PhotoSaver {
    enum SaveError: Error { case denied, failed }

    static func save(_ image: UIImage) async throws {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        let granted: Bool
        switch status {
        case .authorized, .limited:
            granted = true
        case .notDetermined:
            granted = await withCheckedContinuation { cont in
                PHPhotoLibrary.requestAuthorization(for: .addOnly) { s in
                    cont.resume(returning: s == .authorized || s == .limited)
                }
            }
        default:
            granted = false
        }
        guard granted else { throw SaveError.denied }

        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            } completionHandler: { ok, err in
                if ok { cont.resume() }
                else { cont.resume(throwing: err ?? SaveError.failed) }
            }
        }
    }
}
