import SwiftUI

struct StreamInfo: View {
    let info: StreamParameters
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: DesignSystem.Spacing.medium) {
                field(title: "Video Codec", value: info.video.codec.title)
                field(title: "Video Profile Level", value: info.video.profileLevel)
                field(title: "Video bitrate", value: info.video.bitrate.formatted())
                field(title: "Video FPS", value: info.video.fps.formatted())
                field(title: "Audio Codec", value: info.audio.codec.title)
                field(title: "Audio bitrate", value: info.audio.bitrate.formatted())
            }
            .padding(.vertical, DesignSystem.Spacing.extraLarge)
            .padding(.horizontal, DesignSystem.Spacing.medium)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
    
    private func field(title: String, value: String) -> some View {
        LabeledContent(title, value: value)
            .lineLimit(1)
    }
}

#Preview {
    StreamInfo(info: .default)
}
