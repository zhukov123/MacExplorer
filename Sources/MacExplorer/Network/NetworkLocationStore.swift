import Foundation

final class NetworkLocationStore {
    private let userDefaults: UserDefaults
    private let key = "networkLocations"

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    func all() -> [NetworkLocation] {
        guard let data = userDefaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([NetworkLocation].self, from: data)) ?? []
    }

    func save(_ location: NetworkLocation) {
        var locations = all()
        locations.removeAll { $0.path == location.path }
        locations.append(location)
        persist(locations.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending })
    }

    func remove(_ location: NetworkLocation) {
        persist(all().filter { $0 != location })
    }

    private func persist(_ locations: [NetworkLocation]) {
        guard let data = try? JSONEncoder().encode(locations) else { return }
        userDefaults.set(data, forKey: key)
    }
}
