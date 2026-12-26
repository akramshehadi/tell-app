import AppKit

let args = CommandLine.arguments
if args.contains("--unit") { runUnitTests() }

func value(after flag: String) -> String? {
    guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
    return args[i + 1]
}

let mode: LaunchMode
if args.contains("--selftest") {
    guard let path = value(after: "--selftest") else { print("usage: abx --selftest <out.json>"); exit(64) }
    mode = .selftest(path)
} else if args.contains("--overlay") {
    guard let path = value(after: "--overlay") else { print("usage: abx --overlay <out.png>"); exit(64) }
    mode = .overlay(path)
} else {
    mode = .interactive
}

let app = NSApplication.shared
let controller = AppController(mode: mode)
app.delegate = controller
app.setActivationPolicy(.regular)
app.run()
