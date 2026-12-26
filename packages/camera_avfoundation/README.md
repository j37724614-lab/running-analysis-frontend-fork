# camera_avfoundation 0.9.21+2, with one addition

The iPhone camera plugin from pub.dev (BSD, see LICENSE), used through `dependency_overrides` in the
App's pubspec.yaml. Changed here:

- `RecordingPartsWriter.swift` (new): writes the recording a second time in one-second parts, which
  the App uploads during the take (lib/feature/record/live_upload).
- `DefaultCamera.swift`: sets that writer up in `preparePartsWriter`, gives it each recorded frame,
  and ends it with the recording. `setupWriter` gives the parts up when the phone was turned since
  they were set up. The video settings moved to `recordingVideoSettings`, unchanged,
  for both writers.
- `Camera.swift`, `CameraPlugin.swift`: `prepareForVideoRecording` calls `preparePartsWriter`, so
  the second writer never delays the start of a recording.
- `Package.swift`, the podspec: iOS 14 is the minimum (the App needs 16).

To update the plugin: copy the new version over this folder and make these changes again.
