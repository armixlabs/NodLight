import LocalAuthentication

enum DeviceAuth {
    static func check() async throws {
        let context = LAContext()
        let success = try await context.evaluatePolicy(.deviceOwnerAuthentication,
            localizedReason: L("Identität für NodLight bestätigen","Verify your identity for NodLight"))
        if !success { throw CancellationError() }
    }
}
