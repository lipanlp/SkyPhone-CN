#if canImport(Darwin)
import Testing
@testable import CellUseTunnel

@MainActor
struct ExternalLoopbackTests {
    typealias Route = ExistingLocalRoute.Route
    let route = Route(index: 2, address: 123)

    @Test func waitsForInstallation() async throws {
        var attempts = 0
        let selected = try await ExistingLocalRoute.waitForExternal(
            check: {}, currentRoute: { attempts == 2 ? route : nil },
            verifyRoute: { route }, pause: { attempts += 1 })
        #expect(selected == route)
        #expect(attempts == 2)
    }

    @Test func refusesUnverifiedTunnel() async throws {
        do {
            _ = try await ExistingLocalRoute.waitForExternal(
                check: {}, currentRoute: { route }, verifyRoute: { nil })
            Issue.record("An interface alone cannot prove loopback")
        } catch TunnelError.connectionStopped {}
    }

    @Test func rejectsReplacedRoute() async throws {
        var current = route
        do {
            _ = try await ExistingLocalRoute.waitForExternal(
                check: {}, currentRoute: { current }, verifyRoute: {
                    current = Route(index: 3, address: 123)
                    return route
                })
            Issue.record("Route changed during verification")
        } catch TunnelError.connectionStopped {}
    }

    @Test func cancellationWinsOverSuccessfulProbe() async throws {
        var cancelled = false
        do {
            _ = try await ExistingLocalRoute.waitForExternal(
                check: { if cancelled { throw CancellationError() } },
                currentRoute: { route }, verifyRoute: { cancelled = true; return route })
            Issue.record("Adopted a route after disconnect")
        } catch is CancellationError {}
    }

    @Test func absentRouteTimesOutWithoutProbing() async throws {
        var pauses = 0
        do {
            _ = try await ExistingLocalRoute.waitForExternal(
                check: {}, currentRoute: { nil },
                verifyRoute: { Issue.record("Probe without route"); return nil },
                pause: { pauses += 1 })
            Issue.record("Missing tunnel was accepted")
        } catch TunnelError.connectionTimedOut {}
        #expect(pauses == 19)
    }
}
#endif
