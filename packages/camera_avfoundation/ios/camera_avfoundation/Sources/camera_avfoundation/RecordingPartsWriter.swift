import AVFoundation
import UniformTypeIdentifiers

/// Writes the video being recorded a second time, as a fragmented MP4 cut into parts of about one
/// second, so the App can upload it while the take is still going on.
///
/// In the folder the App asked for: 00000.part (the header), 00001.part and so on, then `finished`
/// with the number of parts. When a frame cannot be written, `failed` with the reason instead: the
/// parts are complete or not used. The normal recording never depends on this writer.
public final class RecordingPartsWriter: NSObject, AVAssetWriterDelegate {
  private static let folderLock = NSLock()
  private static var nextFolder: URL?

  /// The next recording also writes its parts into this (existing) folder.
  public static func useForNextRecording(_ folder: URL) {
    folderLock.lock()
    defer { folderLock.unlock() }
    nextFolder = folder
  }

  /// The folder the App asked for, which is then no longer the next one.
  static func claimNextFolder() -> URL? {
    folderLock.lock()
    defer { folderLock.unlock() }
    let folder = nextFolder
    nextFolder = nil
    guard let folder = folder, FileManager.default.fileExists(atPath: folder.path) else { return nil }
    return folder
  }

  /// The parts have no edit list, so B-frames need room before the first frame. The server's join
  /// starts the video at zero again.
  private static let startTime = CMTime(value: 10, timescale: 1)
  private static let partDuration = CMTime(value: 1, timescale: 1)

  private let folder: URL
  private let pictureSize: [NSNumber?]
  private let writer: AVAssetWriter
  private let input: AVAssetWriterInput
  private let adaptor: AVAssetWriterInputPixelBufferAdaptor
  private var firstFrameTime: CMTime?
  private var hasGivenUp = false

  /// Files are written here, in the order the writer gives the parts out.
  private let fileQueue = DispatchQueue(label: "running_analysis.recording_parts")
  private var partCount = 0

  /// Nil when this phone cannot write the parts; `videoSettings` are those of the recording.
  init?(folder: URL, videoSettings: [String: Any]?, pixelBufferAttributes: [String: Any]) {
    guard var settings = videoSettings else { return nil }
    var compression = settings[AVVideoCompressionPropertiesKey] as? [String: Any] ?? [:]
    compression[AVVideoMaxKeyFrameIntervalDurationKey] = Self.partDuration.seconds
    settings[AVVideoCompressionPropertiesKey] = compression

    self.folder = folder
    pictureSize = Self.pictureSize(settings)
    writer = AVAssetWriter(contentType: .mpeg4Movie)
    writer.outputFileTypeProfile = .mpeg4AppleHLS
    writer.preferredOutputSegmentInterval = Self.partDuration
    writer.initialSegmentStartTime = Self.startTime
    guard writer.canApply(outputSettings: settings, forMediaType: .video) else {
      NSLog("[邊錄邊傳] 這支手機不支援分段錄影設定")
      return nil
    }
    input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
    input.expectsMediaDataInRealTime = true
    adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input, sourcePixelBufferAttributes: pixelBufferAttributes)
    super.init()

    guard writer.canAdd(input) else { return nil }
    writer.add(input)
    writer.delegate = self
    guard writer.startWriting() else {
      NSLog("[邊錄邊傳] 無法開始分段：%@", String(describing: writer.error))
      return nil
    }
    writer.startSession(atSourceTime: Self.startTime)
  }

  private static func pictureSize(_ videoSettings: [String: Any]?) -> [NSNumber?] {
    [AVVideoWidthKey, AVVideoHeightKey].map { videoSettings?[$0] as? NSNumber }
  }

  /// Whether a recording with these settings has the picture size of the parts. Not when the phone
  /// was turned after the parts were set up: its frames would be squeezed into them.
  func fits(_ videoSettings: [String: Any]?) -> Bool {
    Self.pictureSize(videoSettings) == pictureSize
  }

  /// A frame the recording has written, with its time there.
  func append(_ frame: CVPixelBuffer, at time: CMTime) {
    guard !hasGivenUp else { return }
    let first = firstFrameTime ?? time
    firstFrameTime = first
    guard writer.status == .writing else {
      giveUp("writer stopped: \(String(describing: writer.error))")
      return
    }
    let partTime = CMTimeAdd(Self.startTime, CMTimeSubtract(time, first))
    guard input.isReadyForMoreMediaData, adaptor.append(frame, withPresentationTime: partTime)
    else {
      giveUp("a frame could not be written: \(String(describing: writer.error))")
      return
    }
  }

  /// The recording has stopped: the last part, then `finished`.
  func finish() {
    guard !hasGivenUp else { return }
    guard firstFrameTime != nil, writer.status == .writing else {
      giveUp("stopped without frames: \(String(describing: writer.error))")
      return
    }
    input.markAsFinished()
    writer.finishWriting { [self] in
      fileQueue.async { [self] in
        if writer.status == .completed {
          write(Data("\(partCount)".utf8), as: "finished")
        } else {
          write(Data("\(String(describing: writer.error))".utf8), as: "failed")
        }
      }
    }
  }

  func giveUp(_ reason: String) {
    guard !hasGivenUp else { return }
    hasGivenUp = true
    NSLog("[邊錄邊傳] 停止分段，改為錄完後整支上傳：%@", reason)
    // not on the camera's queue: cancelling may wait for the encoder, and the recording goes on
    fileQueue.async { [self] in
      if writer.status == .writing { writer.cancelWriting() }
      write(Data(reason.utf8), as: "failed")
    }
  }

  public func assetWriter(
    _ writer: AVAssetWriter,
    didOutputSegmentData segmentData: Data,
    segmentType: AVAssetSegmentType
  ) {
    fileQueue.async { [self] in
      write(segmentData, as: String(format: "%05d.part", partCount))
      partCount += 1
    }
  }

  /// Whole or not at all: the App never reads half a part.
  private func write(_ data: Data, as name: String) {
    do {
      try data.write(to: folder.appendingPathComponent(name), options: .atomic)
    } catch {
      // the App misses the part and uploads the whole video instead
      NSLog("[邊錄邊傳] 無法寫入 %@：%@", name, error.localizedDescription)
    }
  }
}
