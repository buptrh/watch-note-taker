#!/usr/bin/env swift

// move_cursor.swift — nudge the macOS mouse cursor.
//
// Usage:
//   swift scripts/move_cursor.swift                 # nudge +100,+100 from current spot
//   swift scripts/move_cursor.swift  dx dy          # nudge by a relative offset
//   swift scripts/move_cursor.swift  --to x y       # warp to absolute coords
//   swift scripts/move_cursor.swift  --corner       # park it in the far bottom-right corner
//
// Notes:
//   * Coordinates are global display points, origin at the top-left of the main screen.
//   * macOS clamps the cursor to the visible display bounds, so you can't truly leave
//     the screen — --corner pushes it as far out of the way as the system allows.

import CoreGraphics
import Foundation

func currentLocation() -> CGPoint {
    CGEvent(source: nil)?.location ?? .zero
}

func warp(to point: CGPoint) {
    CGWarpMouseCursorPosition(point)
    // Re-associate mouse + cursor so the next physical move starts from here.
    CGAssociateMouseAndMouseCursorPosition(1)
}

let args = Array(CommandLine.arguments.dropFirst())

switch args.first {
case "--corner":
    // A deliberately huge point; macOS clamps it to the corner of the last display.
    warp(to: CGPoint(x: 100_000, y: 100_000))

case "--to":
    guard args.count == 3, let x = Double(args[1]), let y = Double(args[2]) else {
        FileHandle.standardError.write(Data("usage: --to <x> <y>\n".utf8))
        exit(1)
    }
    warp(to: CGPoint(x: x, y: y))

default:
    let dx = args.count >= 1 ? Double(args[0]) ?? 100 : 100
    let dy = args.count >= 2 ? Double(args[1]) ?? 100 : 100
    let from = currentLocation()
    warp(to: CGPoint(x: from.x + dx, y: from.y + dy))
}

let p = currentLocation()
print("cursor now at \(Int(p.x)), \(Int(p.y))")
