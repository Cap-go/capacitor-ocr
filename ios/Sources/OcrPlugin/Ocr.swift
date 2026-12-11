import CoreGraphics
import Foundation
import ImageIO
import UIKit
import Vision

public enum OcrError: LocalizedError {
    case missingInput
    case invalidBase64
    case imageNotFound(String)
    case invalidImage
    case recognitionFailed(String)

    public var errorDescription: String? {
        switch self {
        case .missingInput:
            return "Either 'path' or 'base64' must be provided."
        case .invalidBase64:
            return "The provided 'base64' string could not be decoded into a valid image."
        case .imageNotFound(let path):
            return "Could not load image from path: \(path)"
        case .invalidImage:
            return "The loaded image does not contain valid image data."
        case .recognitionFailed(let message):
            return "OCR recognition failed: \(message)"
        }
    }
}

public struct OcrRequestOptions {
    public let path: String?
    public let base64: String?
    public let recognitionLevel: String?
    public let languages: [String]?
    public let usesLanguageCorrection: Bool

    public init(
        path: String? = nil,
        base64: String? = nil,
        recognitionLevel: String? = nil,
        languages: [String]? = nil,
        usesLanguageCorrection: Bool = true
    ) {
        self.path = path
        self.base64 = base64
        self.recognitionLevel = recognitionLevel
        self.languages = languages
        self.usesLanguageCorrection = usesLanguageCorrection
    }
}

@objc public class Ocr: NSObject {
    private let processingQueue = DispatchQueue(label: "app.capgo.ocr.recognition", qos: .userInitiated)

    public static func stripDataUriPrefix(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("data:"), let commaIndex = trimmed.firstIndex(of: ",") {
            let startIndex = trimmed.index(after: commaIndex)
            return String(trimmed[startIndex...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed
    }

    public static func convertNormalizedBoundingBox(
        _ normalizedRect: CGRect,
        imageWidth: Double,
        imageHeight: Double
    ) -> [String: Double] {
        let left = max(0.0, Double(normalizedRect.origin.x) * imageWidth)
        let top = max(0.0, (1.0 - Double(normalizedRect.origin.y) - Double(normalizedRect.size.height)) * imageHeight)
        let width = max(0.0, Double(normalizedRect.size.width) * imageWidth)
        let height = max(0.0, Double(normalizedRect.size.height) * imageHeight)
        return [
            "left": left,
            "top": top,
            "width": width,
            "height": height
        ]
    }

    public static func extractWordRanges(in text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        var tokenStart: String.Index?

        for index in text.indices {
            let character = text[index]
            if character.isWhitespace {
                if let start = tokenStart {
                    ranges.append(start..<index)
                    tokenStart = nil
                }
            } else if tokenStart == nil {
                tokenStart = index
            }
        }

        if let start = tokenStart {
            ranges.append(start..<text.endIndex)
        }

        return ranges
    }

    public static func cgImagePropertyOrientation(
        from orientation: UIImage.Orientation
    ) -> CGImagePropertyOrientation {
        switch orientation {
        case .up:
            return .up
        case .down:
            return .down
        case .left:
            return .left
        case .right:
            return .right
        case .upMirrored:
            return .upMirrored
        case .downMirrored:
            return .downMirrored
        case .leftMirrored:
            return .leftMirrored
        case .rightMirrored:
            return .rightMirrored
        @unknown default:
            return .up
        }
    }

    public static func orientedImageSize(
        for image: UIImage,
        cgImage: CGImage
    ) -> (width: Double, height: Double) {
        let rawWidth = Double(cgImage.width)
        let rawHeight = Double(cgImage.height)
        switch image.imageOrientation {
        case .left, .leftMirrored, .right, .rightMirrored:
            return (width: rawHeight, height: rawWidth)
        default:
            return (width: rawWidth, height: rawHeight)
        }
    }

    public func isSupported() -> Bool {
        return true
    }

    public func getSupportedLanguages(recognitionLevel: String?) throws -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = parseRecognitionLevel(recognitionLevel)
        return try request.supportedRecognitionLanguages()
    }

    public func recognizeText(
        options: OcrRequestOptions,
        completion: @escaping (Result<[String: Any], Error>) -> Void
    ) {
        processingQueue.async { [weak self] in
            guard let self = self else { return }
            do {
                let image = try self.loadImage(path: options.path, base64: options.base64)
                guard let cgImage = self.resolveCGImage(from: image) else {
                    completion(.failure(OcrError.invalidImage))
                    return
                }

                let orientation = Self.cgImagePropertyOrientation(from: image.imageOrientation)
                let imageSize = Self.orientedImageSize(for: image, cgImage: cgImage)
                let result = try self.performRecognition(
                    cgImage: cgImage,
                    orientation: orientation,
                    imageSize: imageSize,
                    options: options
                )
                completion(.success(result))
            } catch {
                completion(.failure(error))
            }
        }
    }

    private func parseRecognitionLevel(_ level: String?) -> VNRequestTextRecognitionLevel {
        if level?.lowercased() == "fast" {
            return .fast
        }
        return .accurate
    }

    private func loadImage(path: String?, base64: String?) throws -> UIImage {
        if let base64 = base64, !base64.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let cleaned = Self.stripDataUriPrefix(base64)
            guard let data = Data(base64Encoded: cleaned, options: .ignoreUnknownCharacters),
                  let image = UIImage(data: data) else {
                throw OcrError.invalidBase64
            }
            return image
        }

        if let path = path, !path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let resolvedPath = resolveFilePath(path)
            guard FileManager.default.fileExists(atPath: resolvedPath),
                  let image = UIImage(contentsOfFile: resolvedPath) else {
                throw OcrError.imageNotFound(path)
            }
            return image
        }

        throw OcrError.missingInput
    }

    private func resolveFilePath(_ rawPath: String) -> String {
        let trimmed = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("file://") {
            if let url = URL(string: trimmed), url.isFileURL {
                return url.path
            }
            let stripped = String(trimmed.dropFirst("file://".count))
            return stripped.removingPercentEncoding ?? stripped
        }
        return trimmed
    }

    private func resolveCGImage(from image: UIImage) -> CGImage? {
        if let cgImage = image.cgImage {
            return cgImage
        }
        if let ciImage = image.ciImage {
            let context = CIContext(options: nil)
            return context.createCGImage(ciImage, from: ciImage.extent)
        }
        return nil
    }

    private func performRecognition(
        cgImage: CGImage,
        orientation: CGImagePropertyOrientation,
        imageSize: (width: Double, height: Double),
        options: OcrRequestOptions
    ) throws -> [String: Any] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = parseRecognitionLevel(options.recognitionLevel)
        request.usesLanguageCorrection = options.usesLanguageCorrection

        if let languages = options.languages, !languages.isEmpty {
            request.recognitionLanguages = languages
        }

        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: orientation,
            options: [:]
        )

        do {
            try handler.perform([request])
        } catch {
            throw OcrError.recognitionFailed(error.localizedDescription)
        }

        let observations = request.results ?? []
        return mapObservations(observations, imageSize: imageSize)
    }

    private func mapObservations(
        _ observations: [VNRecognizedTextObservation],
        imageSize: (width: Double, height: Double)
    ) -> [String: Any] {
        var blocks: [[String: Any]] = []
        var fullTextLines: [String] = []

        for observation in observations {
            guard let candidate = observation.topCandidates(1).first else {
                continue
            }

            let text = candidate.string
            let confidence = Double(candidate.confidence)
            let lineBoundingBox = Self.convertNormalizedBoundingBox(
                observation.boundingBox,
                imageWidth: imageSize.width,
                imageHeight: imageSize.height
            )
            let elements = buildElements(
                candidate: candidate,
                fallbackRect: observation.boundingBox,
                confidence: confidence,
                imageSize: imageSize
            )

            let line: [String: Any] = [
                "text": text,
                "confidence": confidence,
                "boundingBox": lineBoundingBox,
                "elements": elements
            ]

            let block: [String: Any] = [
                "text": text,
                "confidence": confidence,
                "boundingBox": lineBoundingBox,
                "lines": [line]
            ]

            blocks.append(block)
            fullTextLines.append(text)
        }

        return [
            "text": fullTextLines.joined(separator: "\n"),
            "blocks": blocks
        ]
    }

    private func buildElements(
        candidate: VNRecognizedText,
        fallbackRect: CGRect,
        confidence: Double,
        imageSize: (width: Double, height: Double)
    ) -> [[String: Any]] {
        let wordRanges = Self.extractWordRanges(in: candidate.string)
        return wordRanges.map { range in
            let elementRect = (try? candidate.boundingBox(for: range)?.boundingBox) ?? fallbackRect
            let boundingBox = Self.convertNormalizedBoundingBox(
                elementRect,
                imageWidth: imageSize.width,
                imageHeight: imageSize.height
            )
            return [
                "text": String(candidate.string[range]),
                "confidence": confidence,
                "boundingBox": boundingBox
            ]
        }
    }
}
