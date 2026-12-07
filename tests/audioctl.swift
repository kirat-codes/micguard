// Test helper for MicGuard.
//   audioctl status              -> prints input=, output= and system= lines
//   audioctl inputs              -> lists input devices, one per line: "<name>\t<builtin|other>"
//   audioctl set-input <name>    -> sets the default input to the named device
import CoreAudio
import Foundation

let sys = AudioObjectID(kAudioObjectSystemObject)
func A(_ s: AudioObjectPropertySelector, _ sc: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
    .init(mSelector: s, mScope: sc, mElement: kAudioObjectPropertyElementMain)
}
func devices() -> [AudioDeviceID] {
    var a = A(kAudioHardwarePropertyDevices); var size: UInt32 = 0
    AudioObjectGetPropertyDataSize(sys, &a, 0, nil, &size)
    var ids = [AudioDeviceID](repeating: 0, count: Int(size) / 4)
    AudioObjectGetPropertyData(sys, &a, 0, nil, &size, &ids)
    return ids
}
func name(_ d: AudioDeviceID) -> String {
    var a = A(kAudioObjectPropertyName); var cf: Unmanaged<CFString>?
    var s = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(d, &a, 0, nil, &s, &cf) == noErr, let v = cf else { return "none" }
    return v.takeRetainedValue() as String
}
func u32(_ o: AudioObjectID, _ sel: AudioObjectPropertySelector) -> UInt32 {
    var a = A(sel); var v: UInt32 = 0; var s = UInt32(4)
    AudioObjectGetPropertyData(o, &a, 0, nil, &s, &v); return v
}
func hasInput(_ d: AudioDeviceID) -> Bool {
    var a = A(kAudioDevicePropertyStreams, kAudioObjectPropertyScopeInput); var s: UInt32 = 0
    return AudioObjectGetPropertyDataSize(d, &a, 0, nil, &s) == noErr && s > 0
}

let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "" {
case "status":
    print("input=\(name(u32(sys, kAudioHardwarePropertyDefaultInputDevice)))")
    print("output=\(name(u32(sys, kAudioHardwarePropertyDefaultOutputDevice)))")
    print("system=\(name(u32(sys, kAudioHardwarePropertyDefaultSystemOutputDevice)))")
case "inputs":
    for d in devices() where hasInput(d) {
        let builtin = u32(d, kAudioDevicePropertyTransportType) == kAudioDeviceTransportTypeBuiltIn
        print("\(name(d))\t\(builtin ? "builtin" : "other")")
    }
case "set-input" where args.count > 2:
    guard let d = devices().first(where: { hasInput($0) && name($0) == args[2] }) else {
        print("no input device named \(args[2])"); exit(2)
    }
    var a = A(kAudioHardwarePropertyDefaultInputDevice); var id = d
    exit(AudioObjectSetPropertyData(sys, &a, 0, nil, 4, &id) == noErr ? 0 : 1)
default:
    print("usage: audioctl status | inputs | set-input <name>"); exit(64)
}
