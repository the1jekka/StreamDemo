# Demo RTMP stream app

Simple iOS streaming app (Swift + SwiftUI) that can publish to Twitch (or any RTMP service).

## Features
- RTMP publishing
- H264 video + AAC audio (via HaishinKit)
- Two screens + bottom sheet
  - Stream Configuration (URL + Key)
  - Main Stream Screen (preview + controls)
  - Stream Details bottom sheet when Online
- Controls
  - Switch front/back camera (with missing-camera handling)
  - Mute/unmute microphone
- Streaming information
  - Offline / Connecting / Online / Disconecting / Error
  - Broadcast duration timer
- UX / Permissions
  - Just-in-time camera & microphone permission prompts
  - Clear user-facing error messages + retry path
- Extensibility
  -  Added a posiibility to add VideoEffect to output images

## Twitch settings
- RTMP URL: `rtmp://live.twitch.tv/app`
- Stream key: from Twitch Creator Dashboard → Settings → Stream

## Lifecycle strategy
- When the app goes to background while Online, we stop streaming to avoid stale state.
- When the app goes to active state from background streaming should be resumed automatically.

## Notes 
- DependencyInjection.swift contains very simple implementation of Dependency Injection. (for real project it's better to use more flexible implementation) 
- DesignSystem folder contains very simple implementation of design system. (for real project it's better to use more flexible implementation) 
- Coordinator folder contains very simple implementation of app routing stuff. (for real project it's better to use more flexible implementation) 
- The app supports only portrait orientation due to I noticed a crash inside HaishinKit library on screen rotation. In my view it's not a goal of this project to spend a lot of time debugging and investigating 3rd party library.
- All stream parameters validated by StreamParameters struct. We can add some other validation, but for demo it's not necessary due to predefined parameters are valid.

