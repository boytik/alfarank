import Foundation

struct BackupEnvelope: Codable, Sendable {
    let schemaVersion: Int
    let exportedAt: Int64
    var lists: [RankList]
    var profile: Profile
    var settings: Settings
    var onboarding: OnboardingState?
    var photos: [String: Data]?

    init(data: AppData, exportedAt: Int64, photos: [String: Data]?) {
        schemaVersion = data.schemaVersion; self.exportedAt = exportedAt
        lists = data.lists; profile = data.profile; settings = data.settings
        onboarding = data.onboarding; self.photos = photos
    }

    var appData: AppData {
        AppData(schemaVersion: schemaVersion, lists: lists, profile: profile, settings: settings,
                onboarding: onboarding ?? OnboardingState(step: 5, done: true))
    }

    static func decode(_ bytes: Data) throws -> BackupEnvelope {
        // A backup uses the same versioned data schema, with an export timestamp and optional photos.
        guard bytes.count <= 256 * 1024 * 1024 else { throw RepositoryError.invalidSchema }
        let decoded = try JSONDecoder().decode(BackupEnvelope.self, from: bytes)
        try decoded.validate()
        return decoded
    }
    func validate() throws {
        try Migrations.validate(appData)
        guard exportedAt >= 0, Set(lists.map(\.id)).count == lists.count,
              profile.xp >= 0, profile.xp <= Int.max / 100,
              [profile.totals.duels, profile.totals.listsDone, profile.totals.ties, profile.totals.undos, profile.totals.timeMs].allSatisfy({ $0 >= 0 && $0 <= Int.max / 100 })
        else { throw RepositoryError.invalidSchema }
        var referencedPhotos = Set<String>()
        for list in lists {
            let ids = Set(list.items.map(\.id))
            guard !list.id.isEmpty, list.items.count <= 64, ids.count == list.items.count,
                  list.items.allSatisfy({ !$0.id.isEmpty && !$0.name.isEmpty && $0.name.count <= 40 && $0.seed > 0 }),
                  Set(list.order).count == list.order.count, Set(list.order).isSubset(of: ids),
                  Set(list.pending).count == list.pending.count, Set(list.pending).isSubset(of: ids),
                  list.above.map({ ids.contains($0) }) ?? true,
                  list.manualOrder.map({ $0.count == list.order.count && Set($0) == Set(list.order) }) ?? true,
                  list.tierCuts.map({ $0.count == 4 && $0.allSatisfy { (0...64).contains($0) } && $0.reduce(0,+) == list.order.count && $0[0] >= 1 }) ?? true,
                  Set(list.duels.map(\.id)).count == list.duels.count,
                  list.duels.allSatisfy({ d in d.aId != d.bId && d.decisionMs >= 0 && d.decisionMs <= Int.max / 100 &&
                      (d.voided || (ids.contains(d.aId) && ids.contains(d.bId))) &&
                      (d.winnerId == nil || d.winnerId == d.aId || d.winnerId == d.bId) })
            else { throw RepositoryError.invalidSchema }
            for key in list.items.compactMap(\.photo) {
                guard UUID(uuidString: key)?.uuidString == key else { throw RepositoryError.invalidSchema }
                referencedPhotos.insert(key)
            }
        }
        if let photos {
            guard Set(photos.keys).isSubset(of: referencedPhotos),
                  photos.values.allSatisfy(PhotoStore.isValidBackupPhoto) else { throw RepositoryError.invalidSchema }
        }
    }
}
