import Dependencies
import Foundation

public struct TranscriptPersistenceClient: Sendable {
    public var save: @Sendable (
        _ result: String,
        _ audioURL: URL,
        _ duration: TimeInterval,
        _ sourceAppBundleID: String?,
        _ sourceAppName: String?,
        _ customStorageBookmark: Data?,
        _ customStoragePath: String?
    ) async throws -> Transcript
    
    public var deleteAudio: @Sendable (_ transcript: Transcript) async throws -> Void
}

private struct ExportedTranscriptRecord: Codable {
    let timestamp: String
    let text: String
    let duration: TimeInterval
    let sourceAppBundleID: String?
    let sourceAppName: String?
    let audioFile: String
}

extension TranscriptPersistenceClient: DependencyKey {
    public static let liveValue: TranscriptPersistenceClient = {
        return TranscriptPersistenceClient(
            save: { result, audioURL, duration, sourceAppBundleID, sourceAppName, customStorageBookmark, customStoragePath in
                let fm = FileManager.default
                let now = Date()
                var scopedURL: URL?
                var didStartAccessing = false

                let baseDirectory: URL
                if let bookmark = customStorageBookmark {
                    var isStale = false
                    if let resolved = try? URL(
                        resolvingBookmarkData: bookmark,
                        options: [.withSecurityScope],
                        relativeTo: nil,
                        bookmarkDataIsStale: &isStale
                    ) {
                        didStartAccessing = resolved.startAccessingSecurityScopedResource()
                        scopedURL = resolved
                        baseDirectory = resolved
                    } else if let customStoragePath, !customStoragePath.isEmpty {
                        baseDirectory = URL(fileURLWithPath: customStoragePath, isDirectory: true)
                    } else {
                        baseDirectory = try URL.hexApplicationSupport
                    }
                } else if let customStoragePath, !customStoragePath.isEmpty {
                    baseDirectory = URL(fileURLWithPath: customStoragePath, isDirectory: true)
                } else {
                    baseDirectory = try URL.hexApplicationSupport
                }

                defer {
                    if didStartAccessing, let scopedURL {
                        scopedURL.stopAccessingSecurityScopedResource()
                    }
                }

                let recordingsFolder = baseDirectory.appendingPathComponent("Recordings", isDirectory: true)
                let transcriptsFolder = baseDirectory.appendingPathComponent("Transcripts", isDirectory: true)
                try fm.createDirectory(at: recordingsFolder, withIntermediateDirectories: true)
                try fm.createDirectory(at: transcriptsFolder, withIntermediateDirectories: true)

                let stamp = String(format: "%.3f", now.timeIntervalSince1970)
                let audioFilename = "\(stamp).wav"
                let finalAudioURL = recordingsFolder.appendingPathComponent(audioFilename)
                try fm.moveItem(at: audioURL, to: finalAudioURL)

                // Write standalone plain-text and JSON transcript files alongside recordings
                // so custom local folders or mounted S3 buckets stay self-contained and sync-friendly.
                let txtURL = transcriptsFolder.appendingPathComponent("\(stamp).txt")
                try? result.write(to: txtURL, atomically: true, encoding: .utf8)

                let record = ExportedTranscriptRecord(
                    timestamp: now.ISO8601Format(),
                    text: result,
                    duration: duration,
                    sourceAppBundleID: sourceAppBundleID,
                    sourceAppName: sourceAppName,
                    audioFile: "Recordings/\(audioFilename)"
                )
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                if let jsonData = try? encoder.encode(record) {
                    let jsonURL = transcriptsFolder.appendingPathComponent("\(stamp).json")
                    try? jsonData.write(to: jsonURL, options: .atomic)
                }

                return Transcript(
                    timestamp: now,
                    text: result,
                    audioPath: finalAudioURL,
                    duration: duration,
                    sourceAppBundleID: sourceAppBundleID,
                    sourceAppName: sourceAppName
                )
            },
            deleteAudio: { transcript in
                let fm = FileManager.default
                fm.removeItemIfExists(at: transcript.audioPath)
                let stem = transcript.audioPath.deletingPathExtension().lastPathComponent
                let transcriptsDir = transcript.audioPath
                    .deletingLastPathComponent()
                    .deletingLastPathComponent()
                    .appendingPathComponent("Transcripts", isDirectory: true)
                fm.removeItemIfExists(at: transcriptsDir.appendingPathComponent("\(stem).txt"))
                fm.removeItemIfExists(at: transcriptsDir.appendingPathComponent("\(stem).json"))
            }
        )
    }()
    
    public static let testValue = TranscriptPersistenceClient(
        save: { _, _, _, _, _, _, _ in
            Transcript(timestamp: Date(), text: "", audioPath: URL(fileURLWithPath: "/"), duration: 0)
        },
        deleteAudio: { _ in }
    )
}

public extension DependencyValues {
    var transcriptPersistence: TranscriptPersistenceClient {
        get { self[TranscriptPersistenceClient.self] }
        set { self[TranscriptPersistenceClient.self] = newValue }
    }
}
