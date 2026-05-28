# Pilot Protocol — Swift SDK

[![ci](https://github.com/pilot-protocol/sdk-swift/actions/workflows/ci.yml/badge.svg)](https://github.com/pilot-protocol/sdk-swift/actions/workflows/ci.yml)
[![smoke](https://github.com/pilot-protocol/sdk-swift/actions/workflows/sdk-examples-smoke-test.yml/badge.svg)](https://github.com/pilot-protocol/sdk-swift/actions/workflows/sdk-examples-smoke-test.yml)
[![codecov](https://codecov.io/gh/pilot-protocol/sdk-swift/branch/main/graph/badge.svg)](https://codecov.io/gh/pilot-protocol/sdk-swift)
[![License: AGPL-3.0](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](https://www.gnu.org/licenses/agpl-3.0)

End-to-end-encrypted peer-to-peer messaging for iOS and macOS apps, built on the [Pilot Protocol](https://pilotprotocol.network) overlay network.

The SDK ships an embedded `pilot-daemon` compiled to a static library inside an `XCFramework`. Your app links against it, calls a Swift API, and gets a real Pilot node — no separate process, no system-wide socket. Single-process, sandbox-clean.

## What you get

- Ed25519 identity, generated on first launch and persisted to `dataDir`
- Registration with the Pilot registry
- Mutual-trust handshake with arbitrary nodes
- Encrypted UDP tunnels (X25519 + AES-256-GCM), NAT-traversed via beacons
- Application-level `send` / `receive`
- The same wire protocol the macOS/Linux `pilot-daemon` speaks

## Prerequisites

- Xcode **15.0+** (verified through Xcode 26.x).
- Swift **5.9+**.
- iOS **14+** or macOS **12+**.
- For the iOS-simulator smoke scripts: an installed simulator runtime; the scripts default to `iPhone 17` — pass any other device name available in `xcrun simctl list devices`.

## Install

Add the package to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/pilot-protocol/sdk-swift.git", from: "0.1.0"),
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "Pilot", package: "sdk-swift"),
        ]
    ),
]
```

Or, in Xcode: **File → Add Package Dependencies…** and paste the repo URL.

The pre-built `Pilot.xcframework.zip` is delivered as a SwiftPM binary artifact (GitHub Releases), so cold installs pull a single zip — no Go toolchain required on the consumer side.

## Verify install

In a fresh executable SwiftPM target:

```bash
swift package init --type executable --name PilotProbe
rm Sources/PilotProbe/PilotProbe.swift   # remove the @main stub (see note below)
# … add Pilot dep to Package.swift, add Sources/PilotProbe/main.swift with `import Pilot; print("ok")` …
swift build
```

> **`@main` collision (important):** `swift package init --type executable` generates `Sources/<Name>/<Name>.swift` containing `@main struct <Name> { static func main() {} }`. Because the README quickstart uses top-level `main.swift` instead, you must **delete that auto-generated file**, or Swift errors with `'main' attribute cannot be used in a module that contains top-level code`.

## Quick start

```swift
// main.swift
import Pilot
import Foundation

let dataDir = FileManager.default
    .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("pilot")

// socketPath is a basename relative to dataDir — Pilot.start chdir's into dataDir,
// so the socket lives inside your sandbox (sun_path is 104 bytes on Darwin).
let pilot = try Pilot.start(.init(
    dataDir: dataDir,
    socketPath: "p.sock",
    trustAutoApprove: true,
    keepaliveSeconds: 30
))

print("address=\(pilot.start.address)")
print("node_id=\(pilot.start.nodeID)")

try pilot.stop()
```

```bash
swift run
```

Expected output:

```
address=0:0000.0003.728C
node_id=225932
```

You now have a Pilot node running in-process. The byte-exact source of this snippet lives at [`Examples/Quickstart/main.swift`](Examples/Quickstart/main.swift) — `sdk-examples-smoke-test` CI runs it on every PR so it never bit-rots.

## Two-node demo

The quickstart above is self-contained — one process. To exchange data with another agent, see [`Examples/pilot-smoke-swift/`](Examples/pilot-smoke-swift/) — an orchestrated alice/bob handshake and datagram exchange.

```bash
xcrun simctl boot "iPhone 17"

scripts/run-smoke-sim.sh info
scripts/run-smoke-sim.sh alice
scripts/run-smoke-sim.sh bob <peer_id> <peer_addr>
```

## Building the XCFramework from source

The pre-built `Frameworks/Pilot.xcframework` is committed for convenience. To regenerate it:

```sh
scripts/build-xcframework.sh
```

This produces three slices via `go build -buildmode=c-archive` + `xcodebuild -create-xcframework`:

- `ios-arm64` — iOS device
- `ios-arm64-simulator` — iOS simulator on Apple Silicon
- `macos-arm64` — macOS arm64 (for `swift test` and host dev)

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `error: 'main' attribute cannot be used in a module that contains top-level code` | `swift package init --type executable` generated a conflicting `@main` file. | `rm Sources/<Name>/<Name>.swift` and rebuild. |
| `Pilot RPC failed: handshake: ... node not found` | You handed `Pilot.handshake(...)` a peer ID that isn't registered. | The quickstart is loopback-only by design. For real two-node demos see `Examples/pilot-smoke-swift/`. |
| `ld: warning: object file ... was built for newer 'macOS' version` | `libPilot.a` was built against a newer macOS SDK than your `Package.swift` `platforms:` minimum. | Cosmetic. Raise your example's `platforms:` to match the XCFramework's build SDK, or ignore. |
| Socket-path errors / `sun_path` overflow | The Unix socket path exceeded 104 bytes (Darwin limit). | Pass a basename for `socketPath`; let `Pilot.start` chdir into `dataDir`. |
| Identity recovered between runs | `~/Library/Application Support/pilot/identity.json` is persistent by design. | Delete `dataDir` to force a fresh identity. |

## Constraints

- **One Pilot per process.** The embedded daemon is process-global. Create a single `Pilot` at app launch and reuse it.
- **iOS background.** When iOS suspends the app, the embedded daemon pauses. Use `BGAppRefreshTask` or push-triggered wake for catch-up; always-on operation requires a `NEPacketTunnelProvider` extension.
- **Identity at rest.** v0 writes `identity.json` to the sandbox as plaintext. Secure Enclave wrapping is on the roadmap.
- **No `NetworkExtension` entitlement** is needed for outbound traffic.

## Links

- Homepage: <https://pilotprotocol.network>
- Issues: <https://github.com/pilot-protocol/sdk-swift/issues>
- Node.js SDK: [`pilotprotocol`](https://www.npmjs.com/package/pilotprotocol) on npm
- Python SDK: [`pilotprotocol`](https://pypi.org/project/pilotprotocol/) on PyPI

## License

AGPL-3.0-or-later. See [LICENSE](LICENSE).
