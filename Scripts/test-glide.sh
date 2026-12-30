#!/bin/bash
# Modified by SkyPhone CN contributors.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -swift-version 6 -emit-module -emit-library -module-name CellUse Sources/CellUse/*.swift -o "$tmp/libCellUse.dylib" -emit-module-path "$tmp/CellUse.swiftmodule"
cat >"$tmp/main.swift" <<'SWIFT'
import Foundation
import CellUse
precondition(GlideCommand.local("Scroll down.") == .swipe(fromX:0.5,fromY:0.73,toX:0.5,toY:1.05-0.73,duration:0.5))
precondition(GlideCommand.local("TYPE Hello") == .typeText("Hello"))
precondition(GlideCommand.local("Type " + String(repeating:"x",count:33)) == nil)
precondition(GlideCommand.local("send email") == nil)
precondition(GlideCommand.local("向下滚动。") == GlideCommand.local("scroll down"))
precondition(GlideCommand.local("向上滚动") == GlideCommand.local("scroll up"))
precondition(GlideCommand.local("输入 Hello") == .typeText("Hello"))
precondition(GlideCommand.local("输入Hello") == .typeText("Hello"))
precondition(GlideCommand.local("输入你好") == nil)
precondition(LabelAgent.label("点按 通用") == "通用")
precondition(LabelAgent.label("点击通用。") == "通用")
precondition(LabelAgent.label("点击") == nil)
precondition(LabelAgent.label("Tap General") == "general")
func parse(_ json: String) -> PhoneAction? {
    try? JSONDecoder().decode(GlideAgent.Reply.self, from: Data(json.utf8)).validated()
}
precondition(parse(#"{"action":"tap","x":0.2,"y":0.4}"#) == .tap(x:0.2,y:0.4))
precondition(parse(#"{"action":"tap","x":1.2,"y":0.4}"#) == nil)
precondition(parse(#"{"action":"tap"}"#) == nil)
precondition(parse(#"{"action":"submit"}"#) == nil)
precondition(parse(#"{"action":"type","text":"abc\n"}"#) == nil)
precondition(parse(#"{"action":"finish"}"#) == .finish)
import AppKit
func sample(_ labels: [String]) throws -> PhoneObservation {
    let image = NSImage(size: NSSize(width: 600, height: 1000))
    image.lockFocus()
    NSColor.white.setFill()
    NSRect(x: 0, y: 0, width: 600, height: 1000).fill()
    for (i, text) in labels.enumerated() {
        (text as NSString).draw(at: CGPoint(x:100,y:700-i*200), withAttributes:[.font:NSFont.systemFont(ofSize:48),.foregroundColor:NSColor.black])
    }
    image.unlockFocus()
    let png = NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png, properties:[:])!
    return PhoneObservation(frame:PhoneFrame(runID:UUID(),width:600,height:1000,capturedAt:0),screenshotPNG:png,decisionIndex:0,acceptedTapCount:0)
}
let agent = LabelAgent(target:"general")
let single = try await agent.nextAction(for: sample(["General","Accessibility"]))
guard case .tap(let x,let y) = single.action, (0.2...0.4).contains(x), (0.2...0.35).contains(y) else { fatalError("Unexpected OCR coordinates") }
let duplicate = try await agent.nextAction(for: sample(["General","General"]))
precondition(duplicate.action == .finish)
let missing = try await agent.nextAction(for: sample(["Music"]))
precondition(missing.action == .finish)
let zh = LabelAgent(target:"通用")
let zhResult = try await zh.nextAction(for: sample(["通用","显示与亮度"]))
guard case .tap(let xZH,let yZH) = zhResult.action, (0...0.4).contains(xZH), (0.2...0.35).contains(yZH) else { fatalError("Chinese OCR missed the target") }
let repeated = try await zh.nextAction(for: sample(["通用","通用"]))
precondition(repeated.action == .finish)
print("Glide English and Chinese commands and OCR passed")
SWIFT
swiftc -swift-version 6 -I "$tmp" -L "$tmp" -lCellUse -Xlinker -rpath -Xlinker "$tmp" Examples/CellUseDemo/GlideAgent.swift "$tmp/main.swift" -o "$tmp/check"
"$tmp/check"
