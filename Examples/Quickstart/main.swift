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
