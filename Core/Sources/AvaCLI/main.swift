import AvaCore
import Foundation

let usage = """
Usage: ava <video> [--avif] [--webp] [--gif] [options]

Formats (default: --avif --webp):
  --avif --webp --gif     Formats to write
Options:
  --out <dir>             Output directory (default: next to the video)
  --width <px>            Output width, height follows the aspect ratio
  --fps <n>               Frames per second (default 15)
  --speed <x>             Playback speed (default 1)
  --start <s> --end <s>   Trim range in seconds
  --quality <0-100>       Quality for every selected format
  --loop <n>              Play n times instead of looping forever
  --bounce                Play forward, then backward
  --444                   AVIF with 4:4:4 chroma (libaom instead of SVT-AV1)
  --estimate              Also print the live size estimate and its error
"""

struct Options {
    var input: URL
    var output: URL
    var settings = ConversionSettings()
    var formats: [OutputFormat: FormatSettings] = [:]
    var estimate = false
    var quality: Double?
    var chroma = ChromaSubsampling.yuv420
    var start: Double?
    var end: Double?
}

let formatFlags: [String: OutputFormat] = ["--avif": .avif, "--webp": .webp, "--gif": .gif]

func parse(_ arguments: [String]) throws -> Options {
    guard let path = arguments.first, !path.hasPrefix("-") else { throw CLIError.usage }
    let input = URL(fileURLWithPath: path)
    var options = Options(input: input, output: input.deletingLastPathComponent())
    var iterator = arguments.dropFirst().makeIterator()

    while let argument = iterator.next() {
        if let format = formatFlags[argument] {
            options.formats[format] = .defaults(for: format)
        } else if !applySwitch(argument, to: &options) {
            guard let value = iterator.next() else { throw CLIError.usage }
            try applyValue(argument, value, to: &options)
        }
    }
    return try finalize(options)
}

func applySwitch(_ argument: String, to options: inout Options) -> Bool {
    switch argument {
    case "--bounce": options.settings.bounce = true
    case "--444": options.chroma = .yuv444
    case "--estimate": options.estimate = true
    default: return false
    }
    return true
}

func applyValue(_ argument: String, _ value: String, to options: inout Options) throws {
    if argument == "--out" {
        options.output = URL(fileURLWithPath: value)
        return
    }
    // Bounded so the Int and Int32 conversions further down cannot trap.
    guard let number = Double(value), (0...100_000).contains(number) else { throw CLIError.usage }
    switch argument {
    case "--width": options.settings.targetWidth = Int(number)
    case "--fps": options.settings.fps = number
    case "--speed": options.settings.speed = number
    case "--start": options.start = number
    case "--end": options.end = number
    case "--quality": options.quality = number
    case "--loop": options.settings.loop = .plays(Int(number))
    default: throw CLIError.usage
    }
}

func finalize(_ parsed: Options) throws -> Options {
    var options = parsed
    if options.formats.isEmpty {
        options.formats = [.avif: .defaults(for: .avif), .webp: .defaults(for: .webp)]
    }
    options.formats = options.formats.mapValues { settings in
        var adjusted = settings
        adjusted.quality = options.quality ?? settings.quality
        adjusted.chroma = options.chroma
        return adjusted
    }
    if options.start != nil || options.end != nil {
        let start = options.start ?? 0
        let end = options.end ?? .greatestFiniteMagnitude
        guard start >= 0, start < end else { throw CLIError.usage }
        options.settings.trim = start...end
    }
    return options
}

enum CLIError: Error {
    case usage
}

func size(_ bytes: Int) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
}

func run() async throws {
    let options = try parse(Array(CommandLine.arguments.dropFirst()))
    let info = try await VideoInfo.load(from: options.input)
    let stem = options.input.deletingPathExtension().lastPathComponent
    let settings = options.settings
    if let trim = settings.trim, trim.lowerBound >= info.duration {
        throw CLIError.usage
    }

    var estimates: [OutputFormat: Int] = [:]
    if options.estimate {
        let clock = ContinuousClock.now
        estimates = try await Converter.estimate(url: options.input, settings: settings, formats: options.formats, duration: info.duration)
        print("estimate took \(ContinuousClock.now - clock)")
    }

    let clock = ContinuousClock.now
    let results = try await Converter.export(url: options.input, settings: settings, formats: options.formats)
    print("export took \(ContinuousClock.now - clock)")

    for format in OutputFormat.allCases {
        guard let data = results[format] else { continue }
        let url = options.output.appendingPathComponent("\(stem).\(format.fileExtension)")
        try data.write(to: url)
        var line = "\(format.displayName.padding(toLength: 5, withPad: " ", startingAt: 0)) \(size(data.count))"
        if let estimate = estimates[format], !data.isEmpty {
            let error = Double(estimate - data.count) / Double(data.count) * 100
            line += "  (estimate \(size(estimate)), \(String(format: "%+.0f", error)) %)"
        }
        print("\(line)  \(url.path)")
    }
}

do {
    try await run()
} catch CLIError.usage {
    FileHandle.standardError.write(Data((usage + "\n").utf8))
    exit(64)
} catch {
    FileHandle.standardError.write(Data("error: \(error.localizedDescription)\n".utf8))
    exit(1)
}
