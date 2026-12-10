import Foundation

/// Saves and loads the app state as one JSON file.
///
/// The file lives in the App Group folder, which both the app and the widget can read.
/// If the App Group is not available (it needs the right signing), it falls back to the
/// app's own folder. Then the app works fine, only the home-screen widget cannot see the data.
enum Store {
    static let appGroupID = "group.com.agjeorgi.Antidrink"

    static var sharedFolder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    static var isShared: Bool { sharedFolder != nil }

    /// Where the app keeps its files: the shared App Group folder, or its own Documents folder.
    static var folder: URL {
        sharedFolder ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var fileURL: URL {
        folder.appendingPathComponent("state.json")
    }

    static func load() -> AppState {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? decoder.decode(AppState.self, from: data) else {
            return .initial
        }
        return state
    }

    static func save(_ state: AppState) {
        do {
            let data = try encoder.encode(state)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Antidrink: could not save state: \(error)")
        }
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}
