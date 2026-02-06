import Foundation
import VideoToolbox

struct StreamParameters: Hashable, Codable {
    let audio: Audio
    let video: Video

    static let `default` = StreamParameters(audio: .default, video: .default)
}

// MARK: - Video

extension StreamParameters {
    struct Audio: Hashable, Codable {
        let codec: AudioCodec
        let bitrate: Int
        
        static let `default` = Audio(codec: .aac, bitrate: 128_000)
    }
}

// MARK: - VideoCodec

extension StreamParameters {
    enum VideoCodec: String, Hashable, Codable {
        case h264
        
        var title: String {
            switch self {
            case .h264:
                "H264"
            }
        }
    }
}

// MARK: - Audio

extension StreamParameters {
    struct Video: Hashable, Codable {
        let size: CGSize
        let fps: Float64
        let codec: VideoCodec
        let profileLevel: String
        let bitrate: Int
        
        static let `default` = Video(
            size: CGSize(width: 1080, height: 1920),
            fps: 30,
            codec: .h264,
            profileLevel: kVTProfileLevel_H264_Main_AutoLevel as String,
            bitrate: 2_500_000
        )
    }
}

// MARK: - AudioCodec

extension StreamParameters {
    enum AudioCodec: String, Hashable, Codable {
        case aac
        
        var title: String {
            switch self {
            case .aac:
                "AAC"
            }
        }
    }
}
