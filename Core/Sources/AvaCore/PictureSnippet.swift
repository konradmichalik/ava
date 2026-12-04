import Foundation

/// The `<picture>` element for a web bundle: modern formats as sources, the most compatible one as `<img>`.
public enum PictureSnippet {
    public static func make(baseName: String, formats: Set<OutputFormat>, width: Int, height: Int) -> String {
        let ordered = OutputFormat.allCases.filter(formats.contains)
        guard let fallback = ordered.last else { return "" }
        let name = escape(urlEncoded(baseName))
        let sources = ordered.dropLast().map {
            "  <source srcset=\"\(name).\($0.fileExtension)\" type=\"\($0.mimeType)\">"
        }
        let img = "  <img src=\"\(name).\(fallback.fileExtension)\" width=\"\(width)\" height=\"\(height)\" alt=\"\" loading=\"lazy\">"
        return (["<picture>"] + sources + [img, "</picture>"]).joined(separator: "\n")
    }

    /// `srcset` splits candidates on whitespace and commas, so both must be percent-encoded.
    private static func urlEncoded(_ value: String) -> String {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: ",")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }

    private static func escape(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}
