// Install 3Dster: puts the two plugin files and the Plus Pack into the Resolume folders of this user, as the Windows setup does.
// It needs no administrator, changes nothing else and sends nothing.
//
// Without a window: --quiet installs everything. --plugin leaves the Plus Pack out, --remove takes the plugin out, "--documents=PATH" works in another Documents folder.
// It ends with 0 done, 1 cancelled, 2 no Resolume folder, 3 Resolume is running, 4 a file could not be written or removed.
import AppKit
import Security

let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
let page = "https://jbrick2070.github.io/resolume-cowork-helper-mcp-automation/3dster/"
let files = FileManager.default

struct Trouble: Error { let text: String }

struct Item {
	let folder, name: String
	let plus: Bool ///< Part of the Plus Pack: a show or a preset that the user may have changed. Theirs is kept.
	var keepAs: String? = nil
	var inside: String { Bundle.main.resourcePath! + "/payload/" + folder + "/" + name }
}
let preset = "APC 40 MK II - 3Dster Plus Pack.xml"
let items = [
	Item(folder: "Extra Effects", name: "3Dster.bundle", plus: false),
	Item(folder: "Extra Effects", name: "3DsterFX.bundle", plus: false),
	Item(folder: "Compositions", name: "3Dster Plus Pack.avc", plus: true),
	Item(folder: "Shortcuts/MIDI", name: preset, plus: true, keepAs: ".xml.old"),
]

func exists(_ path: String) -> Bool { var s = stat(); return lstat(path, &s) == 0 }
func isFolder(_ path: String) -> Bool { var yes: ObjCBool = false; return files.fileExists(atPath: path, isDirectory: &yes) && yes.boolValue }
func why(_ error: Error) -> String { ((error as NSError).userInfo[NSUnderlyingErrorKey] as? NSError ?? error as NSError).localizedDescription }
func system() -> String { String(cString: strerror(errno)) }

func homes(_ documents: String) -> [String] { ["/Resolume Avenue", "/Resolume Arena"].map { documents + $0 }.filter(isFolder) }

/// macOS asks the user before a program may look into Documents. False when they said no.
func mayLook(_ documents: String) -> Bool { (try? files.contentsOfDirectory(atPath: documents)) != nil || !exists(documents) }

func resolumeRuns() -> Bool {
	var ids = [pid_t](repeating: 0, count: 8192)
	let bytes = proc_listallpids(&ids, Int32(ids.count * MemoryLayout<pid_t>.size))
	var path = [CChar](repeating: 0, count: 4096)
	return ids.prefix(Int(max(0, bytes))).contains { id in
		id > 0 && proc_pidpath(id, &path, UInt32(path.count)) > 0 && ["Avenue", "Arena"].contains((String(cString: path) as NSString).lastPathComponent)
	}
}

/// Every byte of this program and of what it installs is as it was signed. A test build without a signature passes too.
func whole() -> Bool {
	var code: SecStaticCode?
	guard SecStaticCodeCreateWithPath(Bundle.main.bundleURL as CFURL, [], &code) == errSecSuccess, let code = code else { return false }
	return SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate), nil) == errSecSuccess
}

/// One thing on its way: written beside its place, not in use yet.
struct Ready { let item: Item, path: String, fresh: String }

func failed(_ path: String, _ reason: String) -> Trouble { Trouble(text: "This file could not be written:\n\(path)\n\n\(reason)") }

/// Written beside its place and compared. Nothing that is there is touched. Nil when it is there already.
func prepare(_ item: Item, in home: String) throws -> Ready? {
	let folder = home + "/" + item.folder, path = folder + "/" + item.name, fresh = folder + "/." + item.name + ".new"
	do { try files.createDirectory(atPath: folder, withIntermediateDirectories: true) }
	catch { throw Trouble(text: "This folder could not be made:\n\(folder)\n\n\(why(error))") }
	if item.plus && exists(folder + "/." + item.name + ".icloud") { //macOS 11 to 13 leave only a stand-in here.
		throw Trouble(text: "Your own copy of this file is in iCloud, not on this Mac:\n\(path)\n\nDownload it in the Finder, then install again.")
	}
	if files.contentsEqual(atPath: path, andPath: item.inside) { return nil }
	do {
		if exists(fresh) { try files.removeItem(atPath: fresh) }
		try files.copyItem(atPath: item.inside, toPath: fresh)
	}
	catch { try? files.removeItem(atPath: fresh); throw failed(path, why(error)) }
	guard files.contentsEqual(atPath: fresh, andPath: item.inside) else {
		try? files.removeItem(atPath: fresh)
		throw failed(path, "What was written is not what it should be.")
	}
	return Ready(item: item, path: path, fresh: fresh)
}

/// Gives it a new name, but never the name of something that is there. A disk that cannot promise that is asked first.
func move(_ from: String, _ to: String) -> Bool {
	if renamex_np(from, to, UInt32(RENAME_EXCL)) == 0 { return true }
	guard errno == ENOTSUP || errno == EINVAL else { return false }
	if exists(to) { errno = EEXIST; return false }
	return rename(from, to) == 0
}

/// The new one and the old one change places in one go: a pulled plug leaves one of them whole.
func put(_ ready: Ready) throws {
	let item = ready.item, path = ready.path, fresh = ready.fresh
	defer { try? files.removeItem(atPath: fresh) }
	if item.plus {
		//What the user may have changed is kept, and what comes in between is not written over.
		var kept: String?
		if exists(path) {
			let name = (path as NSString).deletingPathExtension, end = item.keepAs ?? "." + (item.name as NSString).pathExtension
			var n = 1
			while kept == nil {
				let next = "\(name) (your copy\(n > 1 ? " \(n)" : ""))\(end)"
				if move(path, next) { kept = next; break }
				guard errno == EEXIST && n < 1000 else { throw failed(path, system()) }
				n += 1
			}
		}
		guard move(fresh, path) else {
			let reason = system()
			if let kept = kept { _ = move(kept, path) }
			throw failed(path, reason)
		}
		return
	}
	//Another one there: they change places, and the old one goes with the name of the new one.
	if !exists(path) {
		guard rename(fresh, path) == 0 else { throw failed(path, system()) }
	}
	else if renamex_np(fresh, path, UInt32(RENAME_SWAP)) != 0 {
		guard errno == ENOTSUP || errno == EINVAL else { throw failed(path, system()) }
		//A disk that cannot do that: one after the other, and back again when the second step fails.
		let old = (path as NSString).deletingLastPathComponent + "/." + item.name + ".old"
		try? files.removeItem(atPath: old)
		guard rename(path, old) == 0 else { throw failed(path, system()) }
		guard rename(fresh, path) == 0 else { let reason = system(); rename(old, path); throw failed(path, reason) }
		try? files.removeItem(atPath: old)
	}
}

/// Everything is written before anything changes: a full disk or a forbidden folder leaves Avenue and Arena as they were.
func install(_ homes: [String], plus: Bool) throws {
	guard whole() else { throw Trouble(text: "This installer is damaged. Please download it again.") }
	var all: [Ready] = []
	defer { for one in all { try? files.removeItem(atPath: one.fresh) } }
	for home in homes {
		for item in items where !item.plus || plus && home.hasSuffix("Resolume Avenue") { //The show is made for Avenue.
			if let ready = try prepare(item, in: home) { all.append(ready) }
		}
	}
	for one in all { try put(one) }
}

func remove(_ homes: [String]) throws {
	for item in items where !item.plus {
		for home in homes {
			let path = home + "/" + item.folder + "/" + item.name
			guard exists(path) else { continue }
			//Out of the way in one go first: a folder that may not be changed leaves it whole.
			let old = home + "/" + item.folder + "/." + item.name + ".old"
			do {
				if exists(old) { try files.removeItem(atPath: old) }
				try files.moveItem(atPath: path, toPath: old)
				try files.removeItem(atPath: old)
			}
			catch { throw Trouble(text: "This file could not be removed:\n\(path)\n\n\(why(error))") }
		}
	}
}

func installed(_ homes: [String]) -> Bool { homes.contains { home in items.contains { !$0.plus && exists(home + "/" + $0.folder + "/" + $0.name) } } }

//---- The windows.

func ask(_ head: String, _ text: String, _ buttons: [String]) -> Int {
	let alert = NSAlert()
	alert.messageText = head
	alert.informativeText = text
	for title in buttons {
		let button = alert.addButton(withTitle: title)
		if title == "Cancel" || title == "Close" && buttons.count > 1 { button.keyEquivalent = "\u{1b}" }
	}
	NSApp.activate(ignoringOtherApps: true)
	return alert.runModal().rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
}

/// Works while a small window says so. It cannot be closed half way.
func busy(_ text: String, _ work: @escaping () throws -> Void) -> Trouble? {
	let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 320, height: 92), styleMask: [.titled], backing: .buffered, defer: false)
	window.title = "3Dster \(version)"
	let label = NSTextField(labelWithString: text), bar = NSProgressIndicator(frame: NSRect(x: 24, y: 24, width: 272, height: 20))
	label.frame = NSRect(x: 24, y: 52, width: 272, height: 20)
	bar.startAnimation(nil)
	window.contentView!.addSubview(label)
	window.contentView!.addSubview(bar)
	window.center()
	var trouble: Trouble?
	DispatchQueue.global().async {
		do { try work() } catch { trouble = error as? Trouble ?? Trouble(text: why(error)) }
		DispatchQueue.main.async {
			NSApp.stopModal()
			//The loop only looks whether it shall stop when something comes in.
			NSApp.postEvent(NSEvent.otherEvent(with: .applicationDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: 0, data1: 0, data2: 0)!, atStart: true)
		}
	}
	NSApp.runModal(for: window)
	window.orderOut(nil)
	return trouble
}

func open(_ address: String) { NSWorkspace.shared.open(URL(string: address)!) }

func windows(_ documents: String) -> Int32 {
	while true {
		if !homes(documents).isEmpty { break }
		if !mayLook(documents) {
			if ask("3Dster may not open your Documents", "Resolume keeps its plugins there. Open System Settings, Privacy & Security, Files & Folders, and allow \"Install 3Dster\" to use the Documents folder. Then open Install 3Dster again.", ["Open Settings", "Cancel"]) == 0 {
				open("x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders")
			}
			return 1 //What macOS once said to a program holds until it is started again.
		}
		else if ask("Resolume was not found", "There is no Resolume folder in your Documents:\n\(documents)\n\nInstall Resolume and start it once. Then press Retry.", ["Retry", "Cancel"]) != 0 { return 1 }
	}
	let places = homes(documents), have = installed(places), avenue = places.contains { $0.hasSuffix("Resolume Avenue") }
	let text = (avenue ? "The plugin, and a whole show ready to play: 28 tabs, 224 scenes, all moving to your music. Open it and click. A mouse is enough.\n\nHey, got an Akai APC40 mkII? Its profile comes along too (optional)."
		: "3D models that play your music. Free and open source. The show is left out: it needs Resolume Avenue.") + "\n\nIt goes into:\n" + places.map { ($0 as NSString).abbreviatingWithTildeInPath }.joined(separator: "\n")
		+ "\n\nNothing else on your Mac is changed. Your own shows stay as they are."
	let choices = (avenue ? ["Install Everything", "Only the Plugin"] : ["Install"]) + (have ? ["Remove 3Dster"] : []) + ["Cancel"]
	let pressed = choices[ask(have ? "3Dster is already here" : "Install 3Dster \(version)", text, choices)]
	if pressed == "Cancel" { return 1 }
	let away = pressed == "Remove 3Dster", plus = pressed == "Install Everything"
	while resolumeRuns() {
		if ask("Please close Resolume", "Save your show and close Resolume. Then press Retry.", ["Retry", "Cancel"]) != 0 { return 1 }
	}
	if let trouble = busy(away ? "Removing 3Dster…" : "Installing 3Dster…", { if away { try remove(places) } else { try install(places, plus: plus) } }) {
		if ask("That did not work", trouble.text + "\n\nYou can also copy the two files by hand.", ["Close", "Show Me How"]) == 1 { open(page + "#install") }
		return 4
	}
	if away {
		_ = ask("3Dster is removed", "Your shows and the Plus Pack are still there.", ["Close"])
		return 0
	}
	let next = plus ? "1. Start Resolume.\n2. Choose Composition, Open, and pick \"3Dster Plus Pack\".\n3. Under Preferences, Audio, choose the input your music comes in on.\n4. Click any clip. Each of the 28 tabs is another world."
		+ "\n\nHey, got an APC40 mkII? The show brings its profile along: \"\((preset as NSString).deletingPathExtension)\"."
		+ "\n\nFor your own shows: 3Dster is under Sources, 3Dster FX under Effects."
		: "1. Start Resolume.\n2. Look for 3Dster under Sources and drag it onto an empty clip.\n3. Does your music come from the sound input? Open the fold Sound and set Sound From to External."
	switch ask("3Dster is installed", next, ["Done", "Watch the How-to Film", "Read the Guide"]) {
		case 1: open(page + "#how")
		case 2: open(page + "guide.html")
		default: break
	}
	return 0
}

let words = CommandLine.arguments.dropFirst()
let given = words.first { $0.hasPrefix("--documents=") }.map { String($0.dropFirst(12)) }
let documents = given ?? files.urls(for: .documentDirectory, in: .userDomainMask)[0].path
if words.contains("--quiet") {
	let places = homes(documents)
	if places.isEmpty { exit(2) }
	if resolumeRuns() { exit(3) }
	do {
		if words.contains("--remove") { try remove(places) } else { try install(places, plus: !words.contains("--plugin")) }
	}
	catch {
		FileHandle.standardError.write(((error as? Trouble)?.text ?? "\(error)").appending("\n").data(using: .utf8)!)
		exit(4)
	}
	exit(0)
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)
app.finishLaunching()
exit(windows(documents))
