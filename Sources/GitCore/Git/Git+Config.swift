extension Git {
    public func config(_ key: String) async -> String? { await line(["config", "--get", key]) }

    public func setConfig(_ key: String, _ value: String) async throws {
        if value.isEmpty {
            try await run(["config", "--local", "--unset", key], ok: [0, 5])
        } else {
            try await run(["config", "--local", key, value])
        }
    }
}
