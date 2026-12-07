// MicGuard: keeps the default input device on the built-in MacBook microphone.
// Output device is never touched.
import CoreAudio
import Foundation

setvbuf(stdout, nil, _IOLBF, 0)
let sys = AudioObjectID(kAudioObjectSystemObject)

func addr(_ sel: AudioObjectPropertySelector,
          _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: sel, mScope: scope, mElement: kAudioObjectPropertyElementMain)
}

func allDevices() -> [AudioDeviceID] {
    var a = addr(kAudioHardwarePropertyDevices)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(sys, &a, 0, nil, &size) == noErr else { return [] }
    var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
    guard AudioObjectGetPropertyData(sys, &a, 0, nil, &size, &ids) == noErr else { return [] }
    return ids
}

func u32(_ dev: AudioObjectID, _ sel: AudioObjectPropertySelector) -> UInt32? {
    var a = addr(sel)
    var v: UInt32 = 0
    var size = UInt32(MemoryLayout<UInt32>.size)
    return AudioObjectGetPropertyData(dev, &a, 0, nil, &size, &v) == noErr ? v : nil
}

func name(_ dev: AudioDeviceID) -> String {
    var a = addr(kAudioObjectPropertyName)
    var cf: Unmanaged<CFString>?
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(dev, &a, 0, nil, &size, &cf) == noErr, let s = cf else { return "?" }
    return s.takeRetainedValue() as String
}

func hasInput(_ dev: AudioDeviceID) -> Bool {
    var a = addr(kAudioDevicePropertyStreams, kAudioObjectPropertyScopeInput)
    var size: UInt32 = 0
    return AudioObjectGetPropertyDataSize(dev, &a, 0, nil, &size) == noErr && size > 0
}

// The built-in mic: transport type "built-in" and has input streams.
func builtInMic() -> AudioDeviceID? {
    allDevices().first { u32($0, kAudioDevicePropertyTransportType) == kAudioDeviceTransportTypeBuiltIn && hasInput($0) }
}

func enforce() {
    guard let mic = builtInMic() else { return }
    let current = u32(sys, kAudioHardwarePropertyDefaultInputDevice)
    if current == mic { return }
    var a = addr(kAudioHardwarePropertyDefaultInputDevice)
    var id = mic
    let err = AudioObjectSetPropertyData(sys, &a, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &id)
    let from = current.map { name($0) } ?? "none"
    capLog()
    print("\(Date()) input \(from) -> \(name(mic)) (status \(err))")
}

// stdout is the log file launchd opened. Keep it under 256 KB so it never grows without limit.
func capLog() {
    var st = stat()
    if fstat(STDOUT_FILENO, &st) == 0, (st.st_mode & S_IFMT) == S_IFREG, st.st_size > 256 * 1024 {
        ftruncate(STDOUT_FILENO, 0)
    }
}

let q = DispatchQueue.main
for sel in [kAudioHardwarePropertyDefaultInputDevice, kAudioHardwarePropertyDevices] {
    var a = addr(sel)
    // Small delay lets macOS finish its own switch before we override it.
    AudioObjectAddPropertyListenerBlock(sys, &a, q) { _, _ in
        q.asyncAfter(deadline: .now() + 0.5) { enforce() }
    }
}
capLog()
enforce()
print("\(Date()) MicGuard running")
RunLoop.main.run()
