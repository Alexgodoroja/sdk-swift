# Cold-run log — sdk-swift — 2026-05-27

Ticket: [PILOT-43](https://vulturelabs.atlassian.net/browse/PILOT-43) / [PILOT-193](https://vulturelabs.atlassian.net/browse/PILOT-193)

**Environment:** macOS 26.0 host, Xcode 26.5 (Apple Swift 6.3.2). Scratch SwiftPM executable created via `swift package init --type executable --name Quickstart`. Wiped `~/Library/Application Support/pilot/` before starting.

**Verdict: Works cold (almost): YES for install/build/start, NO for the verbatim quickstart code because it dials a placeholder peer.**

**Time-to-first-message:** ~10 s from `swift build` to "daemon running" log line. ~0 s for the embedded daemon to take traffic. Fatal on the `handshake` call ~1 s later.

## Step 1 — Install via SwiftPM

- **Verbatim:** copy-pasted the README `Package.swift` block into a scratch executable target.
- **Resolution:** `https://github.com/pilot-protocol/sdk-swift.git` resolved to **v0.2.0**.
- **Binary artifact:** `Pilot.xcframework.zip` downloaded from `https://github.com/pilot-protocol/sdk-swift/releases/download/v0.2.0/Pilot.xcframework.zip` — present and cached.
- ✅ This is the only SDK that publishes pre-built native binaries that actually arrive cold.

## Step 2 — `swift build`

- ✅ Build succeeded in 8.83 s.
- **Cold-run noise:** `swift package init --type executable` auto-generates `Sources/Quickstart/Quickstart.swift` with `@main struct Quickstart`. Adding the README's `main.swift` produces a compile error:
  ```
  error: 'main' attribute cannot be used in a module that contains top-level code
  ```
  The auto-generated file must be deleted (or the README quickstart wrapped in `@main`). README does not warn the reader.
- **Linker warnings (cosmetic):**
  ```
  ld: warning: object file (libPilot.a[2](go.o)) was built for newer 'macOS' version (26.0) than being linked (12.0)
  ```
  Multiple objects in `libPilot.a` were compiled against macOS 26.0 SDK, but the README's `Package.swift` declares `.macOS(.v12)`. Build still succeeds; warnings are noisy.

## Step 3 — `swift run Quickstart`

- ✅ Daemon launches in-process. Log:
  ```
  INFO handshake service listening port=444
  INFO saved identity path="~/Library/Application Support/pilot/identity.json"
  INFO tunnel encryption enabled scheme=X25519+AES-256-GCM
  INFO tunnel listening addr=[::]:54206
  INFO daemon registered node_id=225932 addr=0:0000.0003.728C endpoint=67.164.77.71:57931
  INFO IPC listening socket=p.sock
  INFO daemon running node_id=225932 addr=0:0000.0003.728C
  ```
- ✅ `pilot.start.address` and `pilot.start.nodeID` resolved successfully (the property names verified against `Sources/Pilot/Pilot.swift:82` — README is structurally correct).
- ❌ **Quickstart fatals on `handshake(peerID: 12345, ...)`**:
  ```
  INFO direct handshake failed, relaying via registry peer_node_id=12345
       error="resolve node 12345: registry: node 12345: node not found"
  Swift/ErrorType.swift:254: Fatal error: Error raised at top level:
    Pilot RPC failed: handshake: daemon: handshake request: handshake relay:
    registry: node 12345: node not found
  ```
  README's quickstart uses `peerID: 12345` as a placeholder; cold-run blows up with `node not found`. A first-time reader has no way to know this isn't expected behaviour.

## Blocking bugs

1. **(doc, blocker)** Quickstart dials a non-existent placeholder peer (`peerID: 12345`). Cold-run fatals. Replace with a self-contained loopback demo against the embedded daemon, then point at `Examples/pilot-smoke-swift/` for the two-node demo.
2. **(doc)** README does not warn about the `swift package init --type executable` `@main` collision. Add the "delete auto-generated `<Name>.swift`" step.

## Cosmetic / minor

3. **(build noise)** Linker warns about `libPilot.a` SDK version vs `Package.swift` minimum. Either lower the libPilot build SDK or raise the README's example `Package.swift` to a closer macOS version.
4. **(doc)** README's `socketPath: "p.sock"` relies on a hidden `chdir(dataDir)` side effect. Surface this constraint in the quickstart, not at the bottom of the file.
5. **(doc)** README references `iPhone 17` simulator — confirm available in Xcode 26.x (verified: yes, it boots cleanly here).

## What works (kept for the rewrite)

- The `Package.swift` snippet works as-is.
- `Pilot.start(...)` API matches the README example.
- Embedded daemon, identity persistence, registry registration, IPC socket — all green on the happy path.
- Pre-built XCFramework via GitHub Releases binary artifact is the right distribution pattern.

## README rewrites needed

- Add Prerequisites: Xcode version, macOS / iOS minimums.
- Add a "Creating the host project" mini-section: `swift package init --type executable`, then **delete the auto-generated `<Name>.swift`** before adding `main.swift`.
- Replace the quickstart's handshake-to-12345 with a self-contained loopback echo — start daemon, send a datagram to its own address, receive it, print, stop.
- Add Verify-install one-liner.
- Add Troubleshooting section: `@main` collision, socket path > 104 bytes, simulator not booted, identity wipe.
- Move the `socketPath` chdir caveat into the quickstart inline comments.

## Full transcript

`/tmp/coldrun-swift-2/Quickstart/` on the host, full output in `b9ugh3npt.output`. Key lines reproduced above.
