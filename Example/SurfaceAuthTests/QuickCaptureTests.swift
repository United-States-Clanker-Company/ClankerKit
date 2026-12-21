import Foundation
import Testing

@Test(arguments: ["NSCameraUsageDescription", "NSPhotoLibraryAddUsageDescription"])
func quickCaptureExplainsEachPermission(_ key: String) {
    let purpose = Bundle.main.object(forInfoDictionaryKey: key) as? String
    #expect(purpose?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false,
            "Set INFOPLIST_KEY_\(key) on the SurfaceAuth target to explain why Quick Capture needs access.")
}
