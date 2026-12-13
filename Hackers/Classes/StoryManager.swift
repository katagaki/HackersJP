//
//  StoryManager.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/28.
//

import Foundation
import SQLite

class StoryManager: ObservableObject {

    let encoder = JSONEncoder()
    let decoder = JSONDecoder()

    private var cacheStorage: [Int: HNItemLocalizable] = [:]
    private let cacheLock = NSLock()
    @Published var cacheSize: Int64 = 0

    @Published private(set) var readStoryIDs: Set<Int> = []
    private var readStoryOrder: [Int] = []
    private let readStoryLimit = 2000

    let database: Connection?

    // SQLite table definition
    let cacheTable = Table("cache")
    let colId = SQLite.Expression<Int>("id")
    let colData = SQLite.Expression<Data>("data")
    let colCacheDate = SQLite.Expression<Date>("cache_date")

    init() {
        // Open database in group container
        database = Self.openDatabase()
        if let database = database {
            do {
                let cacheTable = self.cacheTable
                let colId = self.colId
                let colData = self.colData
                let colCacheDate = self.colCacheDate
                try database.run(cacheTable.create(ifNotExists: true) { table in
                    table.column(colId, primaryKey: true)
                    table.column(colData)
                    table.column(colCacheDate)
                })
            } catch {
                #if DEBUG
                debugPrint("Failed to create table: \(error.localizedDescription)")
                #endif
            }
        }

        migrateFromUserDefaults()
        loadCacheFromDB()
        readStoryOrder = UserDefaults.standard.array(forKey: "ReadStoryIDs") as? [Int] ?? []
        readStoryIDs = Set(readStoryOrder)
    }

    var cachedItems: [HNItemLocalizable] {
        cacheLock.withLock { Array(cacheStorage.values) }
    }

    func cachedItem(id: Int) -> HNItemLocalizable? {
        cacheLock.withLock { cacheStorage[id] }
    }

    func setCachedItem(_ item: HNItemLocalizable) {
        cacheLock.withLock { cacheStorage[item.id] = item }
    }

    func removeCachedItems(where shouldRemove: (HNItemLocalizable) -> Bool) {
        cacheLock.withLock { cacheStorage = cacheStorage.filter { !shouldRemove($0.value) } }
    }

    func isRead(_ id: Int) -> Bool {
        readStoryIDs.contains(id)
    }

    func markAsRead(_ id: Int) {
        guard !readStoryIDs.contains(id) else { return }
        readStoryIDs.insert(id)
        readStoryOrder.append(id)
        if readStoryOrder.count > readStoryLimit {
            let overflow = readStoryOrder.prefix(readStoryOrder.count - readStoryLimit)
            readStoryIDs.subtract(overflow)
            readStoryOrder.removeFirst(overflow.count)
        }
        UserDefaults.standard.set(readStoryOrder, forKey: "ReadStoryIDs")
    }

    private static func openDatabase() -> Connection? {
        guard let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.tsubuzaki.Hackers"
        ) else {
            #if DEBUG
            debugPrint("Failed to find group container.")
            #endif
            return nil
        }
        let databasePath = containerURL.appendingPathComponent("Cache.hackers").path
        do {
            return try Connection(databasePath)
        } catch {
            #if DEBUG
            debugPrint("Failed to open database: \(error.localizedDescription)")
            #endif
            return nil
        }
    }

    private func migrateFromUserDefaults() {
        let defaults = UserDefaults.standard
        guard let data = defaults.data(forKey: "MiniCache") else { return }
        guard let database = database else { return }
        do {
            let oldCache = try decoder.decode([Int: HNItemLocalizable].self, from: data)
            if !oldCache.isEmpty {
                try database.transaction {
                    for (id, item) in oldCache {
                        let itemData = try self.encoder.encode(item)
                        try database.run(self.cacheTable.insert(or: .ignore,
                                                          self.colId <- id,
                                                          self.colData <- itemData,
                                                          self.colCacheDate <- item.cacheDate ?? Date()))
                    }
                }
                #if DEBUG
                debugPrint("Migrated \(oldCache.count) item(s) from UserDefaults to SQLite.")
                #endif
            }
        } catch {
            #if DEBUG
            debugPrint("Failed to migrate old cache: \(error.localizedDescription)")
            #endif
        }
        defaults.removeObject(forKey: "MiniCache")
    }

    private func loadCacheFromDB() {
        guard let database = database else { return }
        do {
            var loaded: [Int: HNItemLocalizable] = [:]
            for row in try database.prepare(cacheTable) {
                let data = row[colData]
                var item = try decoder.decode(HNItemLocalizable.self, from: data)
                item.cacheDate = row[colCacheDate]
                loaded[row[colId]] = item
            }
            cacheLock.withLock { cacheStorage = loaded }
            #if DEBUG
            debugPrint("\(loaded.count) item(s) loaded from cache.")
            #endif
            updateCacheSize()
        } catch {
            #if DEBUG
            debugPrint("Failed to load cache: \(error.localizedDescription)")
            #endif
        }
    }

    func updateCacheSize() {
        guard database != nil else {
            cacheSize = 0
            return
        }
        do {
            if let containerURL = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: "group.com.tsubuzaki.Hackers"
            ) {
                let databasePath = containerURL.appendingPathComponent("Cache.hackers").path
                let attrs = try FileManager.default.attributesOfItem(atPath: databasePath)
                let fileSize = attrs[.size] as? Int64 ?? 0
                DispatchQueue.main.async {
                    self.cacheSize = fileSize
                }
            }
        } catch {
            #if DEBUG
            debugPrint("Failed to get cache size: \(error.localizedDescription)")
            #endif
        }
    }
}
