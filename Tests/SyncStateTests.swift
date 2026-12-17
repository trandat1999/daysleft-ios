import Testing

/// Launch only tries CloudKit when sync is asked for, Pro is active, and iCloud is signed in.
struct SyncStateTests {
    @Test func triesCloudKitOnlyWhenEverythingIsReady() {
        #expect(Persistence.syncBlocker(requested: true, isPro: true, hasICloudAccount: true) == nil)
    }

    @Test func explainsWhySyncIsNotRunning() {
        #expect(Persistence.syncBlocker(requested: false, isPro: true, hasICloudAccount: true) == .off)
        #expect(Persistence.syncBlocker(requested: true, isPro: false, hasICloudAccount: true) == .needsPro)
        #expect(Persistence.syncBlocker(requested: true, isPro: true, hasICloudAccount: false) == .noAccount)
        // Pro comes first: a lapsed user without iCloud is told about Pro, which they can fix in the app.
        #expect(Persistence.syncBlocker(requested: true, isPro: false, hasICloudAccount: false) == .needsPro)
    }
}
