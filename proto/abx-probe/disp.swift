import AppKit
for s in NSScreen.screens {
    print(s.localizedName, s.frame.size, "scale", s.backingScaleFactor, "maxFPS", s.maximumFramesPerSecond, "minInterval", s.minimumRefreshInterval, "maxInterval", s.maximumRefreshInterval)
    if let id = s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID { let mm = CGDisplayScreenSize(id); print("mm", mm) }
}
