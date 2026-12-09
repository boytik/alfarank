import XCTest
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
@testable import AlphaRank

@MainActor final class BackupTests: XCTestCase {
    func testBackupRoundTripAndInvalidDoesNotReplaceData() async throws {
        let firstRoot = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let secondRoot = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:firstRoot); try? FileManager.default.removeItem(at:secondRoot) }
        let first = DataRepository(root:firstRoot), second = DataRepository(root:secondRoot)
        let context = try XCTUnwrap(CGContext(data:nil,width:64,height:32,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue))
        let image = try XCTUnwrap(context.makeImage())
        let encoded=NSMutableData()
        let destination=try XCTUnwrap(CGImageDestinationCreateWithData(encoded,UTType.png.identifier as CFString,1,nil))
        CGImageDestinationAddImage(destination,image,nil); XCTAssertTrue(CGImageDestinationFinalize(destination))
        let key = try await first.photos.put(encoded as Data)
        var data = AppData()
        data.onboarding = OnboardingState(step:5,done:true)
        data.lists = [RankList(id:"r",title:"Two",emoji:"",category:.food,status:.done,
                              items:[Item(id:"a",name:"A",photo:key,seed:1),Item(id:"b",name:"B",seed:2)],
                              order:["a","b"],manualOrder:["b","a"],tierCuts:[1,1,0,0])]
        try await first.save(data)
        let backup=try BackupEnvelope.decode(try await first.makeBackup(data:data,includePhotos:true))
        let restored=try await second.restoreBackup(backup)
        XCTAssertEqual(restored,data)
        let actualPhoto=try await second.photos.get(key)
        let originalPhoto=try await first.photos.get(key)
        XCTAssertEqual(actualPhoto,originalPhoto)
        XCTAssertThrowsError(try BackupEnvelope.decode(Data("invalid".utf8)))
        var broken=backup; broken.lists[0].order=["unknown"]
        do { _=try await second.restoreBackup(broken); XCTFail("Invalid data accepted") } catch {}
        let saved=try await second.load(); XCTAssertEqual(saved,data)
        let noPhotos=try BackupEnvelope.decode(try await first.makeBackup(data:data,includePhotos:false))
        let without=try await second.restoreBackup(noPhotos)
        XCTAssertNil(without.lists[0].items[0].photo)
        let photos=try await second.photos.list(); XCTAssertTrue(photos.isEmpty)
    }

    func testDeleteRequiresExactConfirmation() async throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let store=AppStore(repository:DataRepository(root:root)); await store.load()
        _=await store.createDraft()
        let refused=await store.deleteAllData(confirmation:"delete"); XCTAssertFalse(refused)
        XCTAssertEqual(store.data.lists.count,1)
        let deleted=await store.deleteAllData(confirmation:"DELETE"); XCTAssertTrue(deleted)
        XCTAssertEqual(store.data,AppData())
    }
}
