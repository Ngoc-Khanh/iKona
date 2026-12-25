// Captures the compact island beside the notch and measures how close its content comes to the notch.
//
//   swift scripts/island-clearance.swift [--frames 20] [--interval-ms 40] [--min-gap 4]
//                                        [--extent-leading 0] [--extent-trailing 0] [--out DIR]
//                                        [--lit 0.35] [--analyze DIR]
//
// Bring up the compact state to check first (play music, press a volume key, …), then run it. With
// --frames it samples an animation; --analyze measures frames saved by an earlier run. It exits 1 if a
// frame puts content under the notch or closer to it than --min-gap points, a frame can't be read or no
// frame shows content, 2 if no screen has a notch, and 64 for a bad option. The terminal needs Screen Recording permission. See docs/DESIGN.md, "Verification".
import AppKit

struct Options {
    var frames = 1
    var intervalMilliseconds = 40
    var minimumGap: CGFloat = 4
    var extentLeading: CGFloat = 0
    var extentTrailing: CGFloat = 0
    var outputDirectory = "/tmp/ikona-island-clearance"
    /// Measure the frames already in this directory instead of capturing new ones.
    var analyzeDirectory: String?
    var litLevel: CGFloat = 0.35

    init(arguments: [String]) {
        var iterator = arguments.dropFirst().makeIterator()
        while let flag = iterator.next() {
            guard let value = iterator.next() else { Self.usage("missing value for \(flag)") }
            switch flag {
            case "--frames": frames = Int(Self.number(value, for: flag, minimum: 1, maximum: 1000))
            case "--interval-ms": intervalMilliseconds = Int(Self.number(value, for: flag, minimum: 0, maximum: 10000))
            case "--min-gap": minimumGap = Self.number(value, for: flag, minimum: 0)
            case "--extent-leading": extentLeading = Self.number(value, for: flag, minimum: 0)
            case "--extent-trailing": extentTrailing = Self.number(value, for: flag, minimum: 0)
            case "--out": outputDirectory = value
            case "--analyze": analyzeDirectory = value
            case "--lit": litLevel = Self.number(value, for: flag, minimum: 0)
            default: Self.usage("unknown option \(flag)")
            }
        }
    }

    private static func number(_ value: String, for flag: String, minimum: Double, maximum: Double = 10000) -> CGFloat {
        guard let number = Double(value), number >= minimum, number <= maximum else {
            usage("\(flag) needs a number from \(minimum) to \(maximum), got \(value)")
        }
        return CGFloat(number)
    }

    static func usage(_ message: String) -> Never {
        FileHandle.standardError.write(Data("island-clearance: \(message)\n".utf8))
        exit(64)
    }
}

/// The notch and the compact island around it, in global top-left points as `screencapture -R` takes them.
struct Layout {
    /// Matches `IslandMetrics.compactSideWidth`.
    static let compactSideWidth: CGFloat = 38
    /// Columns this close to the island's outer edges are skipped: its rounded corners show the wallpaper.
    static let outerEdgeMargin: CGFloat = 4

    let notchMinX: CGFloat
    let notchMaxX: CGFloat
    let top: CGFloat
    let height: CGFloat
    let islandMinX: CGFloat
    let islandMaxX: CGFloat

    init?(options: Options) {
        // The first screen is the primary one: its bottom-left is the origin of AppKit's global
        // coordinates and its top-left the origin of `screencapture`'s, so only y flips between them.
        guard let screen = NSScreen.screens.first(where: { $0.auxiliaryTopLeftArea != nil }),
              let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea,
              let primaryHeight = NSScreen.screens.first?.frame.height
        else { return nil }
        // The areas beside the notch start at the screen's edges; their widths place the notch.
        notchMinX = screen.frame.minX + left.width
        notchMaxX = screen.frame.maxX - right.width
        top = primaryHeight - screen.frame.maxY
        height = screen.safeAreaInsets.top
        islandMinX = notchMinX - Self.compactSideWidth - options.extentLeading
        islandMaxX = notchMaxX + Self.compactSideWidth + options.extentTrailing
    }

    var captureRect: CGRect { CGRect(x: islandMinX, y: top, width: islandMaxX - islandMinX, height: height) }
}

/// Lit pixels found in one frame, as global x ranges in points.
struct FrameReport {
    /// Darker than this is the island's black body.
    static let islandLevel: CGFloat = 0.04

    var leading: ClosedRange<CGFloat>?
    var underNotch: ClosedRange<CGFloat>?
    var trailing: ClosedRange<CGFloat>?

    /// `litLevel`: brighter than this counts as content; dimmer pixels are the island or the halo of
    /// content blurring in or out during a swap.
    init?(image path: String, layout: Layout, litLevel: CGFloat) {
        guard let data = FileManager.default.contents(atPath: path), let bitmap = NSBitmapImageRep(data: data) else {
            return nil
        }
        func level(_ column: Int, _ row: Int) -> CGFloat {
            guard let color = bitmap.colorAt(x: column, y: row)?.usingColorSpace(.deviceRGB) else { return 0 }
            return max(color.redComponent, color.greenComponent, color.blueComponent)
        }
        let scale = CGFloat(bitmap.pixelsWide) / layout.captureRect.width
        let firstRow = Int(2 * scale), lastRow = bitmap.pixelsHigh - Int(3 * scale)
        // The island may be narrower than the capture while it closes onto the notch to swap activities:
        // find its black body across the middle row so the wallpaper beside it is not taken for content.
        let middleRow = bitmap.pixelsHigh / 2
        let islandStart = (0..<bitmap.pixelsWide).first { level($0, middleRow) < Self.islandLevel } ?? 0
        let islandEnd = (0..<bitmap.pixelsWide).last { level($0, middleRow) < Self.islandLevel } ?? bitmap.pixelsWide
        let margin = Int(Layout.outerEdgeMargin * scale)
        let firstColumn = islandStart + margin, lastColumn = islandEnd - margin
        guard firstRow < lastRow, firstColumn < lastColumn else { return }
        // Otherwise the island has closed onto the notch for a swap: nothing beside it to measure.
        for column in firstColumn..<lastColumn {
            let isLit = (firstRow..<lastRow).contains { level(column, $0) > litLevel }
            guard isLit else { continue }
            let minX = layout.islandMinX + CGFloat(column) / scale
            let range = minX...(minX + 1 / scale)
            if range.upperBound <= layout.notchMinX {
                leading = leading.map { $0.lowerBound...range.upperBound } ?? range
            } else if range.lowerBound >= layout.notchMaxX {
                trailing = trailing.map { $0.lowerBound...range.upperBound } ?? range
            } else {
                underNotch = underNotch.map { $0.lowerBound...range.upperBound } ?? range
            }
        }
    }

    /// The smallest distance from lit content beside the notch to the notch edge, `nil` if none.
    func gap(to layout: Layout) -> CGFloat? {
        let gaps = [leading.map { layout.notchMinX - $0.upperBound }, trailing.map { $0.lowerBound - layout.notchMaxX }]
        return gaps.compactMap { $0 }.min()
    }
}

func describe(_ range: ClosedRange<CGFloat>?) -> String {
    range.map { String(format: "%.1f–%.1f", $0.lowerBound, $0.upperBound) } ?? "none"
}

let options = Options(arguments: CommandLine.arguments)
guard let layout = Layout(options: options) else {
    print("No screen with a notch: check the floating layout by eye.")
    exit(2)
}
/// Captures `options.frames` shots of the compact island, or lists the frames `--analyze` points at.
func framePaths(layout: Layout, options: Options) throws -> [String] {
    if let directory = options.analyzeDirectory {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: directory) else {
            Options.usage("cannot read \(directory)")
        }
        return names.filter { $0.hasSuffix(".png") }.sorted().map { "\(directory)/\($0)" }
    }
    try FileManager.default.createDirectory(atPath: options.outputDirectory, withIntermediateDirectories: true)
    let rect = layout.captureRect
    let region = "\(Int(rect.minX)),\(Int(rect.minY)),\(Int(rect.width.rounded(.up))),\(Int(rect.height.rounded(.up)))"
    var paths: [String] = []
    for index in 0..<max(1, options.frames) {
        let path = "\(options.outputDirectory)/frame-\(String(format: "%02d", index)).png"
        let capture = Process()
        capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        capture.arguments = ["-x", "-R", region, path]
        try capture.run()
        capture.waitUntilExit()
        guard capture.terminationStatus == 0 else {
            Options.usage("screencapture failed (status \(capture.terminationStatus)); check Screen Recording permission")
        }
        paths.append(path)
        if index + 1 < options.frames { usleep(useconds_t(options.intervalMilliseconds * 1000)) }
    }
    return paths
}

let paths: [String]
do {
    paths = try framePaths(layout: layout, options: options)
} catch {
    Options.usage("capture failed: \(error.localizedDescription)")
}
guard !paths.isEmpty else { Options.usage("no PNG frames in \(options.analyzeDirectory ?? options.outputDirectory)") }
print(String(format: "Notch x %.1f–%.1f, island x %.1f–%.1f, height %.0f pt; frames in %@",
             layout.notchMinX, layout.notchMaxX, layout.islandMinX, layout.islandMaxX, layout.height,
             options.analyzeDirectory ?? options.outputDirectory))
var failed = false
var smallestGap: CGFloat?
for (index, path) in paths.enumerated() {
    guard let report = FrameReport(image: path, layout: layout, litLevel: options.litLevel) else {
        print(String(format: "frame %02d  ✘ could not read %@", index, path))
        failed = true
        continue
    }
    let gap = report.gap(to: layout)
    smallestGap = [smallestGap, gap].compactMap { $0 }.min()
    let tooClose = gap.map { $0 < options.minimumGap } ?? false
    if report.underNotch != nil || tooClose { failed = true }
    print(String(format: "frame %02d  leading %@  under notch %@  trailing %@  gap %@%@", index,
                 describe(report.leading), describe(report.underNotch), describe(report.trailing),
                 gap.map { String(format: "%.1f pt", $0) } ?? "–",
                 report.underNotch != nil ? "  ✘ under the notch" : tooClose ? "  ✘ too close" : ""))
}
if let smallestGap {
    print(String(format: "Smallest gap to the notch: %.1f pt (minimum %.1f).", smallestGap, options.minimumGap))
} else {
    // Nothing measured usually means the state was not on screen yet: never report that as a pass.
    print("✘ No content found beside the notch: bring up the compact state, then run again.")
    failed = true
}
exit(failed ? 1 : 0)
