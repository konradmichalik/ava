import AppKit
import AvaCore
import Foundation

/// Single source of truth for the window. Views read it and call its methods, nothing else mutates it.
@MainActor
final class AppState: ObservableObject {
    enum Phase: Equatable {
        case empty
        case loading
        case ready
    }

    @Published private(set) var phase: Phase = .empty
    @Published private(set) var videoURL: URL?
    @Published private(set) var info: VideoInfo?
    /// Size of the opened file, for the "smaller than the original" comparisons.
    @Published private(set) var sourceBytes = 0
    /// The source file's size scaled to the trimmed range, so trimming alone does not count as a saving.
    var trimmedSourceBytes: Int {
        guard let duration = info?.duration, duration > 0 else { return 0 }
        return Int(Double(sourceBytes) * (trim.upperBound - trim.lowerBound) / duration)
    }
    @Published var trim: ClosedRange<Double> = 0...0 {
        didSet { scheduleEstimate() }
    }
    @Published var crop = CGRect.fullFrame {
        didSet { scheduleEstimate() }
    }
    @Published private(set) var cropAspect: CropAspect = .free
    @Published var isCropping = false
    @Published var preferences: Preferences {
        didSet {
            store.save(preferences)
            scheduleEstimate()
        }
    }
    @Published private(set) var estimates: [OutputFormat: Int] = [:]
    @Published private(set) var isEstimating = false
    @Published var exportProgress: Double?
    @Published var exportRun: ExportRun?
    @Published var lastExport: ExportResult?
    /// Esc dismisses the sheet without calling `closePreview`, so the temp files go whenever the value is replaced.
    @Published var preview: FormatPreview? {
        didSet {
            guard let old = oldValue, old.id != preview?.id else { return }
            try? FileManager.default.removeItem(at: old.fileURL)
            try? FileManager.default.removeItem(at: old.pageURL)
        }
    }
    @Published var loadingPreview: OutputFormat?
    @Published var errorMessage: String?

    private let store: PreferencesStore
    private var estimateTask: Task<Void, Never>?
    /// A cancelled estimate can finish after its successor started; only the latest one clears the flag.
    private var estimateGeneration = 0
    var exportTask: Task<Void, Never>?

    init(store: PreferencesStore = PreferencesStore()) {
        self.store = store
        preferences = store.load()
    }

    var enabledFormats: [OutputFormat: FormatSettings] {
        preferences.formats.filter(\.value.enabled)
    }

    var conversionSettings: ConversionSettings {
        var settings = preferences.conversionSettings
        settings.trim = trim
        settings.crop = crop
        return settings
    }

    var outputGeometry: OutputGeometry? {
        guard let info else { return nil }
        return OutputGeometry(sourceSize: info.size, crop: crop, targetWidth: preferences.targetWidth)
    }

    var frameCount: Int {
        FrameTimeline(range: trim, settings: conversionSettings).entries.count
    }

    /// The exact size once a format is exported, the estimate before.
    func displayedSize(for format: OutputFormat) -> DisplayedSize? {
        if let bytes = lastExport?.sizes[format] {
            return DisplayedSize(bytes: bytes, isExact: true)
        }
        return estimates[format].map { DisplayedSize(bytes: $0, isExact: false) }
    }

    // MARK: - Loading

    func open(_ url: URL) {
        guard VideoTypes.accepts(url) else {
            errorMessage = "\(url.lastPathComponent) is not a video file Ava can read."
            return
        }
        estimateTask?.cancel()
        exportTask?.cancel()
        phase = .loading
        Task {
            do {
                let info = try await VideoInfo.load(from: url)
                self.sourceBytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                self.videoURL = url
                self.info = info
                self.estimates = [:]
                self.lastExport = nil
                self.resetCrop()
                self.trim = 0...info.duration
                self.phase = .ready
                self.scheduleEstimate()
            } catch {
                self.phase = self.videoURL == nil ? .empty : .ready
                self.errorMessage = "\(url.lastPathComponent) could not be opened. \(error.localizedDescription)"
            }
        }
    }

    func showOpenPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = VideoTypes.all
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        open(url)
    }

    // MARK: - Editing

    func setCropAspect(_ aspect: CropAspect) {
        cropAspect = aspect
        guard let info else { return }
        if aspect != .free {
            crop = aspect.centeredRect(videoSize: info.size)
        }
        isCropping = aspect != .free || isCropping
    }

    func resetCrop() {
        cropAspect = .free
        crop = .fullFrame
        isCropping = false
    }

    func apply(_ preset: Preset) {
        let sourceWidth = outputGeometry.map { Int($0.cropPixels.width) } ?? preset.maxWidth
        preferences = preferences.applying(preset, sourceWidth: sourceWidth)
    }

    // MARK: - Estimates

    /// Debounced: every settings change cancels the running estimate and starts a new one after 300 ms.
    func scheduleEstimate() {
        estimateTask?.cancel()
        guard phase == .ready, let url = videoURL, let info else { return }
        let settings = conversionSettings
        let formats = enabledFormats
        lastExport = nil
        estimateGeneration += 1
        let generation = estimateGeneration
        estimateTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            isEstimating = true
            defer {
                if generation == estimateGeneration { isEstimating = false }
            }
            do {
                let result = try await Converter.estimate(url: url, settings: settings, formats: formats, duration: info.duration)
                guard !Task.isCancelled else { return }
                estimates = result
            } catch {
                guard !Task.isCancelled else { return }
                estimates = [:]
            }
        }
    }
}

struct ExportResult: Equatable {
    let plan: ExportPlan
    let sizes: [OutputFormat: Int]
    let width: Int
    let height: Int

    var snippet: String {
        PictureSnippet.make(baseName: plan.baseName, formats: Set(plan.formats), width: width, height: height)
    }
}

struct DisplayedSize: Equatable {
    let bytes: Int
    let isExact: Bool
}

struct FormatPreview: Identifiable {
    let format: OutputFormat
    let fileURL: URL
    let bytes: Int
    let width: Int
    let height: Int

    var id: String { fileURL.path }

    /// The HTML wrapper WebKit loads, next to the image so it can read it.
    var pageURL: URL { fileURL.deletingPathExtension().appendingPathExtension("html") }
}
