import Foundation
import UIKit
import Vision
import PDFKit
import Compression

/// Прочитанный файл, который уходит в модель вместе с сообщением.
struct Attachment: Equatable {
    let name: String
    let content: String
}

enum AttachmentError: LocalizedError {
    case unsupported(String)
    case unreadable

    var errorDescription: String? {
        switch self {
        case .unsupported(let ext): return "Формат «.\(ext)» не поддерживается."
        case .unreadable: return "Не удалось прочитать файл или в нём нет текста."
        }
    }
}

/// Читает файлы: текст и код, PDF, презентации .pptx, фото (распознавание текста через Vision).
enum AttachmentReader {
    static let maxChars = 60_000

    static let textExtensions: Set<String> = [
        "txt", "md", "log", "csv", "json", "xml", "yaml", "yml", "ini", "cfg", "conf", "toml",
        "c", "h", "cpp", "cc", "cxx", "hpp", "hh", "cs", "py", "js", "ts", "swift", "java", "kt",
        "go", "rs", "rb", "php", "html", "css", "sh", "sql", "m", "mm", "asm", "s", "cmake", "gradle"
    ]

    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "heif", "tif", "tiff", "bmp", "gif"]

    static func read(_ url: URL) async throws -> Attachment {
        try await Task.detached(priority: .userInitiated) {
            try readSync(url)
        }.value
    }

    private static func readSync(_ url: URL) throws -> Attachment {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }

        let ext = url.pathExtension.lowercased()
        let name = url.lastPathComponent
        let text: String

        if textExtensions.contains(ext) {
            text = try decodeText(Data(contentsOf: url))
        } else if ext == "pdf" {
            text = try pdfText(url)
        } else if ext == "pptx" {
            text = try pptxText(Data(contentsOf: url))
        } else if imageExtensions.contains(ext) {
            text = try recognizeText(in: Data(contentsOf: url))
        } else {
            // Неизвестное расширение: пробуем как текст (многие лог-файлы без расширения).
            guard let data = try? Data(contentsOf: url), let decoded = String(data: data, encoding: .utf8) else {
                throw AttachmentError.unsupported(ext.isEmpty ? "без расширения" : ext)
            }
            text = decoded
        }

        let clipped = text.count > maxChars ? String(text.prefix(maxChars)) + "\n...[обрезано]" : text
        guard !clipped.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AttachmentError.unreadable
        }
        return Attachment(name: name, content: clipped)
    }

    private static func decodeText(_ data: Data) throws -> String {
        if let text = String(data: data, encoding: .utf8) { return text }
        if let text = String(data: data, encoding: .isoLatin1) { return text }
        throw AttachmentError.unreadable
    }

    private static func pdfText(_ url: URL) throws -> String {
        guard let document = PDFDocument(url: url) else { throw AttachmentError.unreadable }
        return document.string ?? ""
    }

    /// Фото в текст: Vision OCR, русский и английский.
    private static func recognizeText(in data: Data) throws -> String {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else {
            throw AttachmentError.unreadable
        }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["ru-RU", "en-US"]

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        return lines.joined(separator: "\n")
    }

    /// .pptx — это zip с XML. Достаём текст из ppt/slides/slideN.xml.
    private static func pptxText(_ data: Data) throws -> String {
        let slides = try ZipArchiveReader.entries(data, prefix: "ppt/slides/slide", suffix: ".xml")
        guard !slides.isEmpty else { throw AttachmentError.unreadable }

        let ordered = slides.sorted { slideNumber($0.name) < slideNumber($1.name) }
        return ordered.enumerated().map { index, entry in
            let xml = String(decoding: entry.data, as: UTF8.self)
            let texts = textRuns(in: xml)
            return "--- Слайд \(index + 1) ---\n" + texts.joined(separator: " ")
        }
        .joined(separator: "\n\n")
    }

    private static func slideNumber(_ name: String) -> Int {
        Int(name.filter { $0.isNumber }) ?? 0
    }

    private static func textRuns(in xml: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: "<a:t>([^<]*)</a:t>") else { return [] }
        let range = NSRange(xml.startIndex..., in: xml)
        return regex.matches(in: xml, range: range).compactMap { match -> String? in
            guard let r = Range(match.range(at: 1), in: xml) else { return nil }
            return decodeXMLEntities(String(xml[r]))
        }
    }

    private static func decodeXMLEntities(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
    }
}

/// Минимальный чтец zip (central directory + deflate через Compression).
enum ZipArchiveReader {
    struct Entry {
        let name: String
        let data: Data
    }

    static func entries(_ data: Data, prefix: String, suffix: String) throws -> [Entry] {
        let b = [UInt8](data)
        guard let eocd = findEndOfCentralDirectory(b) else { throw AttachmentError.unreadable }

        let count = Int(u16(b, eocd + 10))
        var offset = Int(u32(b, eocd + 16))
        var result: [Entry] = []

        for _ in 0..<count {
            guard offset + 46 <= b.count, u32(b, offset) == 0x0201_4b50 else { break }

            let method = u16(b, offset + 10)
            let compressedSize = Int(u32(b, offset + 20))
            let uncompressedSize = Int(u32(b, offset + 24))
            let nameLength = Int(u16(b, offset + 28))
            let extraLength = Int(u16(b, offset + 30))
            let commentLength = Int(u16(b, offset + 32))
            let localOffset = Int(u32(b, offset + 42))

            let nameStart = offset + 46
            guard nameStart + nameLength <= b.count else { break }
            let name = String(decoding: b[nameStart..<(nameStart + nameLength)], as: UTF8.self)
            offset += 46 + nameLength + extraLength + commentLength

            guard name.hasPrefix(prefix), name.hasSuffix(suffix) else { continue }
            guard localOffset + 30 <= b.count, u32(b, localOffset) == 0x0403_4b50 else { continue }

            let localNameLength = Int(u16(b, localOffset + 26))
            let localExtraLength = Int(u16(b, localOffset + 28))
            let dataStart = localOffset + 30 + localNameLength + localExtraLength
            guard dataStart + compressedSize <= b.count else { continue }

            let raw = Array(b[dataStart..<(dataStart + compressedSize)])
            let content: [UInt8]?
            if method == 0 {
                content = raw
            } else if method == 8 {
                content = inflate(raw, size: uncompressedSize)
            } else {
                content = nil
            }
            if let content {
                result.append(Entry(name: name, data: Data(content)))
            }
        }
        return result
    }

    private static func findEndOfCentralDirectory(_ b: [UInt8]) -> Int? {
        guard b.count >= 22 else { return nil }
        let lowest = max(0, b.count - 65_557)
        var i = b.count - 22
        while i >= lowest {
            if u32(b, i) == 0x0605_4b50 { return i }
            i -= 1
        }
        return nil
    }

    private static func inflate(_ source: [UInt8], size: Int) -> [UInt8]? {
        guard size > 0 else { return nil }
        var destination = [UInt8](repeating: 0, count: size)
        let written = compression_decode_buffer(&destination, size, source, source.count, nil, COMPRESSION_ZLIB)
        guard written > 0 else { return nil }
        return Array(destination.prefix(written))
    }

    private static func u16(_ b: [UInt8], _ i: Int) -> UInt16 {
        UInt16(b[i]) | (UInt16(b[i + 1]) << 8)
    }

    private static func u32(_ b: [UInt8], _ i: Int) -> UInt32 {
        UInt32(b[i]) | (UInt32(b[i + 1]) << 8) | (UInt32(b[i + 2]) << 16) | (UInt32(b[i + 3]) << 24)
    }
}
