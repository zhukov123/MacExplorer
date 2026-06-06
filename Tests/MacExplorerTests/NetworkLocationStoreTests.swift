import XCTest
@testable import MacExplorer

final class NetworkLocationStoreTests: XCTestCase {
    private var userDefaults: UserDefaults!
    private var suiteName: String!

    override func setUpWithError() throws {
        suiteName = "MacExplorerTests.\(UUID().uuidString)"
        userDefaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        userDefaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDownWithError() throws {
        userDefaults.removePersistentDomain(forName: suiteName)
        userDefaults = nil
        suiteName = nil
    }

    func testSaveAndLoadNetworkFavorite() {
        let store = NetworkLocationStore(userDefaults: userDefaults)
        let location = NetworkLocation(displayName: "Shared Files", path: "smb://server/share", username: nil)

        store.save(location)

        XCTAssertEqual(store.all(), [location])
    }

    func testSaveReplacesExistingPathWithoutDuplicating() {
        let store = NetworkLocationStore(userDefaults: userDefaults)

        store.save(NetworkLocation(displayName: "Old", path: "smb://server/share", username: nil))
        store.save(NetworkLocation(displayName: "New", path: "smb://server/share", username: "user"))

        XCTAssertEqual(store.all(), [NetworkLocation(displayName: "New", path: "smb://server/share", username: "user")])
    }

    func testRemoveNetworkFavorite() {
        let store = NetworkLocationStore(userDefaults: userDefaults)
        let location = NetworkLocation(displayName: "Shared Files", path: "smb://server/share", username: nil)

        store.save(location)
        store.remove(location)

        XCTAssertTrue(store.all().isEmpty)
    }
}
