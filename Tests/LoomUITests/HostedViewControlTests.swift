import AppKit
import XCTest
@testable import LoomCompiler
@testable import LoomCore
@testable import LoomUI

final class HostedViewControlTests: XCTestCase {
    static let behaviors = [
        "1. A hosted view takes the frame the document gives its Media",
        "2. With keepsSize it keeps its own size and only moves to the Media's origin",
        "3. The Media's .value reaches onValue on every update, so a host can place or hide the view from the document",
        "4. It follows its ancestors' opacity by default and their motion only when asked",
    ]

    private var windows: [NSWindow] = []

    override func tearDown() {
        windows.forEach { $0.close() }
        windows = []
        super.tearDown()
    }

    private func makeView(_ source: String, controls: [String: LoomHostedViewControl]) throws -> LoomView {
        let view = LoomView(document: try Document(data: LoomCompiler.compile(source).encoded()), frame: NSRect(x: 0, y: 0, width: 300, height: 400))
        view.media = { element, _ in controls[element.style.image] }
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 400), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        windows.append(window)
        view.updateNow()
        CATransaction.flush()
        return view
    }

    func testFramesSizeAndValue() throws {
        var values: [Double] = []
        let filled = LoomHostedViewControl(NSView())
        let sized = LoomHostedViewControl(NSView(frame: NSRect(x: 0, y: 0, width: 40, height: 12)), keepsSize: true)
        let placed = LoomHostedViewControl(NSView(), onValue: { values.append($0) })
        let source = """
        state step = 1
        ZStack(alignment: .topLeading) {
            Media("filled").frame(width: 120, height: 30).margin(leading: 10, top: 20)
            Media("sized").frame(width: 200, height: 50).margin(leading: 30, top: 60)
            Media("placed").value(step).frame(width: 50, height: 50).margin(top: 200)
        }
        """
        let view = try makeView(source, controls: ["filled": filled, "sized": sized, "placed": placed])
        XCTAssertEqual(filled.view.frame.size, CGSize(width: 120, height: 30))
        XCTAssertEqual(sized.view.frame.size, CGSize(width: 40, height: 12))
        XCTAssertEqual(sized.view.convert(sized.view.bounds, to: view).minX, 30)
        XCTAssertEqual(filled.view.convert(filled.view.bounds, to: view).minX, 10)
        XCTAssertEqual(values.last, 1)
        view.runtime.set("step", .int(2))
        view.updateNow()
        XCTAssertEqual(values.last, 2)
    }

    func testFollowDefaults() {
        let plain = LoomHostedViewControl(NSView())
        XCTAssertTrue(plain.followsAncestorOpacity)
        XCTAssertFalse(plain.followsAncestorMotion)
        let moving = LoomHostedViewControl(NSView(), followsAncestorMotion: true)
        XCTAssertTrue(moving.followsAncestorMotion)
    }
}
