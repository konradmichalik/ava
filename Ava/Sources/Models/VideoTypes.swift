import UniformTypeIdentifiers

/// Containers AVFoundation opens, limited to the common ones (DV, M2V and VOB are left out). `Info.plist` repeats them for Open With and the Finder service;
/// `VideoTypesTests` keeps both lists equal. `public.movie` would also offer WebM and MKV, which fail to open.
enum VideoTypes {
    static let identifiers = [
        "com.apple.quicktime-movie",
        "public.mpeg-4",
        "com.apple.m4v-video",
        "public.3gpp",
        "public.3gpp2",
        "public.avi",
        "public.mpeg",
        "public.mpeg-2-transport-stream",
        "public.avchd-mpeg-2-transport-stream"
    ]

    static var all: [UTType] {
        identifiers.compactMap { UTType($0) }
    }

    /// The window drop accepts any file, so this is the check that keeps WebM and MKV out there too.
    static func accepts(_ url: URL) -> Bool {
        guard let type = UTType(filenameExtension: url.pathExtension) else { return false }
        return all.contains { type.conforms(to: $0) }
    }
}
