import Foundation
import Photos

enum PhotoLibraryError: Error { case denied }
@MainActor final class NativePhotoLibrary: PhotoLibraryService {
    func saveImage(_ data: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw PhotoLibraryError.denied }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
        }
    }
}
