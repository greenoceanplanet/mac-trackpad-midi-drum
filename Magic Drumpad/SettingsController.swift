//
//  SettingsController.swift
//  Magic Drumpad
//
//  Created by Damiaan on 4/08/18.
//  Copyright © 2018 Damiaan Dufaux. All rights reserved.
//

import Cocoa

/// A pad arrangement: rows from bottom to top, each holding MIDI notes from left to right.
struct PadLayout {
	/// Identifies the layout in saved settings, so it must never change.
	let id: Int
	let name: String
	var rows: [[UInt8]]

	var notes: [UInt8] { return rows.flatMap { $0 } }

	/// Index in `notes` of the pad at a normalized (0...1) trackpad position.
	func padIndex(x: Float, y: Float) -> Int {
		func slot(_ position: Float, of count: Int) -> Int {
			return Int(max(0, min(position * Float(count), Float(count - 1))))
		}
		let row = slot(y, of: rows.count)
		return rows[..<row].reduce(0) { $0 + $1.count } + slot(x, of: rows[row].count)
	}

	static let all = [
		PadLayout(id: 0, name: "3 pads", rows: [[36], [40, 46]]),
		PadLayout(id: 1, name: "4 pads (2 × 2)", rows: [[36, 38], [42, 46]]),
		PadLayout(id: 2, name: "6 pads (2 × 3)", rows: [[36, 38, 42], [45, 49, 46]]),
		PadLayout(id: 3, name: "8 pads (2 × 4)", rows: [[36, 38, 46, 42], [49, 48, 47, 51]]),
		PadLayout(id: 5, name: "12 pads (3 × 4)", rows: [
			[36, 38, 46, 42], [49, 48, 45, 41], [52, 56, 57, 51]
		]),
		PadLayout(id: 4, name: "16 pads (4 × 4)", rows: [
			[36, 37, 38, 39], [40, 41, 42, 43], [44, 45, 46, 47], [48, 49, 50, 51]
		])
	]

	/// The same arrangement with other notes, given in the order of `notes`.
	func replacingNotes(with newNotes: [UInt8]) -> PadLayout {
		var remaining = newNotes[...]
		var copy = self
		copy.rows = rows.map { row in
			defer { remaining = remaining.dropFirst(row.count) }
			return Array(remaining.prefix(row.count))
		}
		return copy
	}

	/// All selectable notes with their menu titles, in ascending order.
	static let noteChoices = noteNames.sorted { $0.key < $1.key }.map { (note: $0.key, title: "\($0.key)  \($0.value)") }

	/// General MIDI percussion names.
	static let noteNames: [UInt8: String] = [
		35: "Kick 2", 36: "Kick", 37: "Side Stick", 38: "Snare", 39: "Clap",
		40: "Snare 2", 41: "Low Floor Tom", 42: "Closed Hat", 43: "High Floor Tom",
		44: "Pedal Hat", 45: "Low Tom", 46: "Open Hat", 47: "Low-Mid Tom",
		48: "Hi-Mid Tom", 49: "Crash", 50: "High Tom", 51: "Ride", 52: "China",
		53: "Ride Bell", 54: "Tambourine", 55: "Splash", 56: "Cowbell", 57: "Crash 2",
		58: "Vibraslap", 59: "Ride 2", 60: "High Bongo", 61: "Low Bongo",
		62: "Mute High Conga", 63: "Open High Conga", 64: "Low Conga",
		65: "High Timbale", 66: "Low Timbale", 67: "High Agogo", 68: "Low Agogo",
		69: "Cabasa", 70: "Maracas", 71: "Short Whistle", 72: "Long Whistle",
		73: "Short Guiro", 74: "Long Guiro", 75: "Claves", 76: "High Wood Block",
		77: "Low Wood Block", 78: "Mute Cuica", 79: "Open Cuica",
		80: "Mute Triangle", 81: "Open Triangle"
	]
}

let midiSender = try! MidiSender(name: "Trackpad MIDI Drum")
let soundDrummers = ["drum1", "drum3", "drum2"].map {
	SoundPlayer(withSound: NSDataAsset(name: $0)!.data)
}

/// The selected layout and output. Changed on the main thread, read on the touch thread.
class PadSettings {
	static let shared = PadSettings()
	static let layoutDidChange = Notification.Name("PadLayoutDidChange")
	static let appearanceDidChange = Notification.Name("PadAppearanceDidChange")
	static let nameSizes: ClosedRange<CGFloat> = 10...30
	static let artOpacities: ClosedRange<CGFloat> = 0.05...1
	static let slotCount = 5

	private let defaults = UserDefaults.standard
	private let lock = NSLock()
	private var current: (layout: PadLayout, players: [Player])

	private init() {
		defaults.register(defaults: ["sendsMidi": true])
		current = (PadLayout.all[0], [])
		reload()
	}

	/// The selected slot. Each slot keeps its own layout and notes.
	var slot: Int {
		get { return max(0, min(defaults.integer(forKey: "slot"), PadSettings.slotCount - 1)) }
		set {
			defaults.set(newValue, forKey: "slot")
			layoutChanged()
		}
	}

	var layoutIndex: Int {
		get {
			let eightPads = 3
			let id = defaults.object(forKey: slotKey("layout")) as? Int ?? eightPads
			return PadLayout.all.firstIndex { $0.id == id } ?? eightPads
		}
		set {
			defaults.set(PadLayout.all[newValue].id, forKey: slotKey("layout"))
			layoutChanged()
		}
	}

	/// The first slot uses the plain key, which holds settings saved before slots existed.
	private func slotKey(_ key: String) -> String {
		return slot == 0 ? key : "\(key).slot\(slot + 1)"
	}

	private func layoutChanged() {
		reload()
		NotificationCenter.default.post(name: PadSettings.layoutDidChange, object: self)
	}

	var sendsMidi: Bool {
		get { return defaults.bool(forKey: "sendsMidi") }
		set {
			defaults.set(newValue, forKey: "sendsMidi")
			reload()
		}
	}

	/// Whether the app's windows stay above those of other apps.
	var alwaysOnTop: Bool {
		get { return defaults.bool(forKey: "alwaysOnTop") }
		set { defaults.set(newValue, forKey: "alwaysOnTop") }
	}

	/// Font size of the names on the pads.
	var nameSize: CGFloat {
		get { return number(forKey: "nameSize", default: 14, in: PadSettings.nameSizes) }
		set { setAppearance(Double(newValue), forKey: "nameSize") }
	}

	var showsArt: Bool {
		get { return defaults.object(forKey: "showsArt") as? Bool ?? true }
		set { setAppearance(newValue, forKey: "showsArt") }
	}

	/// Faint by default, so that the finger marks and hit colors stand out.
	var artOpacity: CGFloat {
		get { return number(forKey: "artOpacity", default: 0.15, in: PadSettings.artOpacities) }
		set { setAppearance(Double(newValue), forKey: "artOpacity") }
	}

	private func number(forKey key: String, default value: Double, in range: ClosedRange<CGFloat>) -> CGFloat {
		let saved = CGFloat(defaults.object(forKey: key) as? Double ?? value)
		return min(max(saved, range.lowerBound), range.upperBound)
	}

	private func setAppearance(_ value: Any, forKey key: String) {
		defaults.set(value, forKey: key)
		NotificationCenter.default.post(name: PadSettings.appearanceDidChange, object: self)
	}

	/// The last frame of the main window, in screen coordinates.
	var windowFrame: CGRect? {
		get { return defaults.string(forKey: "windowFrame").map { NSRectFromString($0) } }
		set { defaults.set(newValue.map { NSStringFromRect($0) }, forKey: "windowFrame") }
	}

	var windowLevel: NSWindow.Level { return alwaysOnTop ? .floating : .normal }

	var layout: PadLayout { return snapshot().layout }

	func pad(x: Float, y: Float) -> (index: Int, player: Player) {
		let (layout, players) = snapshot()
		let index = layout.padIndex(x: x, y: y)
		return (index, players[index])
	}

	private func snapshot() -> (layout: PadLayout, players: [Player]) {
		lock.lock()
		defer { lock.unlock() }
		return current
	}

	/// Assigns a note to one pad of the selected layout.
	func setNote(_ note: UInt8, forPad index: Int) {
		var notes = layout.notes
		notes[index] = note
		saveNotes(notes)
	}

	/// Restores the default notes of the selected layout.
	func resetNotes() {
		saveNotes(nil)
	}

	private func saveNotes(_ notes: [UInt8]?) {
		var saved = defaults.dictionary(forKey: slotKey("notes")) ?? [:]
		saved[String(layout.id)] = notes?.map { Int($0) }
		defaults.set(saved, forKey: slotKey("notes"))
		layoutChanged()
	}

	private func reload() {
		var layout = PadLayout.all[layoutIndex]
		if let saved = defaults.dictionary(forKey: slotKey("notes"))?[String(layout.id)] as? [Int] {
			let notes = saved.compactMap { UInt8(exactly: $0) }.filter { PadLayout.noteNames[$0] != nil }
			if notes.count == layout.notes.count {
				layout = layout.replacingNotes(with: notes)
			}
		}
		let players: [Player]
		if sendsMidi {
			players = layout.notes.map { MidiPlayer(note: $0, sender: midiSender) }
		} else {
			// Only three sounds are bundled, so larger layouts repeat them.
			players = layout.notes.indices.map { soundDrummers[$0 % soundDrummers.count] }
		}
		lock.lock()
		current = (layout, players)
		lock.unlock()
	}
}

class SettingsController: NSViewController {
	@IBOutlet weak var midiSwitch: NSButton!
	@IBOutlet weak var slotPopup: NSPopUpButton!
	@IBOutlet weak var layoutPopup: NSPopUpButton!
	/// One pop-up per pad, arranged like the trackpad.
	let noteGrid = NSStackView()
	let nameSizeSlider = NSSlider()
	let nameSizeLabel = NSTextField(labelWithString: "")
	let artSwitch = NSButton(checkboxWithTitle: "Show drum pictures", target: nil, action: nil)
	let artOpacitySlider = NSSlider()
	let artOpacityLabel = NSTextField(labelWithString: "")

	override func viewDidLoad() {
		super.viewDidLoad()
		noteGrid.orientation = .vertical
		noteGrid.spacing = 8
		let resetButton = NSButton(title: "Reset Notes", target: self, action: #selector(resetNotes))
		artSwitch.target = self
		artSwitch.action = #selector(changeArtVisibility)
		let appearance = NSGridView(views: [
			sliderRow("Name size:", nameSizeSlider, nameSizeLabel, range: PadSettings.nameSizes, action: #selector(changeNameSize)),
			[NSGridCell.emptyContentView, artSwitch],
			sliderRow("Picture strength:", artOpacitySlider, artOpacityLabel, range: PadSettings.artOpacities, action: #selector(changeArtOpacity))
		])
		appearance.rowSpacing = 10
		appearance.column(at: 0).xPlacement = .trailing
		appearance.rowAlignment = .firstBaseline
		for subview in [noteGrid, resetButton, appearance] {
			subview.translatesAutoresizingMaskIntoConstraints = false
			view.addSubview(subview)
		}
		NSLayoutConstraint.activate([
			noteGrid.topAnchor.constraint(equalTo: layoutPopup.bottomAnchor, constant: 16),
			noteGrid.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
			noteGrid.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
			resetButton.topAnchor.constraint(equalTo: noteGrid.bottomAnchor, constant: 16),
			resetButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
			appearance.topAnchor.constraint(equalTo: resetButton.bottomAnchor, constant: 16),
			appearance.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
			appearance.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -20),
			appearance.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20)
		])
		NotificationCenter.default.addObserver(self, selector: #selector(updateControls), name: PadSettings.layoutDidChange, object: nil)
	}

	func sliderRow(_ title: String, _ slider: NSSlider, _ valueLabel: NSTextField, range: ClosedRange<CGFloat>, action: Selector) -> [NSView] {
		slider.minValue = Double(range.lowerBound)
		slider.maxValue = Double(range.upperBound)
		slider.target = self
		slider.action = action
		slider.widthAnchor.constraint(equalToConstant: 160).isActive = true
		valueLabel.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
		return [NSTextField(labelWithString: title), slider, valueLabel]
	}

	override func viewWillAppear() {
		super.viewWillAppear()
		view.window?.level = PadSettings.shared.windowLevel
		midiSwitch.state = PadSettings.shared.sendsMidi ? .on : .off
		slotPopup.removeAllItems()
		slotPopup.addItems(withTitles: (1...PadSettings.slotCount).map { "Slot \($0)" })
		layoutPopup.removeAllItems()
		layoutPopup.addItems(withTitles: PadLayout.all.map { $0.name })
		updateControls()
	}

	func rebuildNoteGrid() {
		noteGrid.arrangedSubviews.forEach { $0.removeFromSuperview() }
		var padIndex = 0
		var rowViews = [NSStackView]()
		for row in PadSettings.shared.layout.rows {
			let popups = row.map { note -> NSPopUpButton in
				let popup = NSPopUpButton(title: "", target: self, action: #selector(changeNote))
				popup.removeAllItems()
				for (number, title) in PadLayout.noteChoices {
					popup.addItem(withTitle: title)
					popup.lastItem?.tag = Int(number)
				}
				popup.selectItem(withTag: Int(note))
				popup.tag = padIndex
				padIndex += 1
				return popup
			}
			let rowView = NSStackView(views: popups)
			rowView.distribution = .fillEqually
			rowViews.append(rowView)
		}
		// Rows run from bottom to top, stack views from top to bottom.
		for rowView in rowViews.reversed() {
			noteGrid.addArrangedSubview(rowView)
			rowView.widthAnchor.constraint(equalTo: noteGrid.widthAnchor).isActive = true
		}
		view.window?.setContentSize(view.fittingSize)
	}

	@objc func changeNote(_ sender: NSPopUpButton) {
		PadSettings.shared.setNote(UInt8(sender.selectedTag()), forPad: sender.tag)
	}

	@objc func changeNameSize(_ sender: NSSlider) {
		PadSettings.shared.nameSize = CGFloat(sender.doubleValue.rounded())
		showAppearance()
	}

	@objc func changeArtVisibility(_ sender: NSButton) {
		PadSettings.shared.showsArt = sender.state == .on
		showAppearance()
	}

	@objc func changeArtOpacity(_ sender: NSSlider) {
		PadSettings.shared.artOpacity = CGFloat((sender.doubleValue * 100).rounded() / 100)
		showAppearance()
	}

	func showAppearance() {
		let settings = PadSettings.shared
		nameSizeSlider.doubleValue = Double(settings.nameSize)
		nameSizeLabel.stringValue = "\(Int(settings.nameSize)) pt"
		artSwitch.state = settings.showsArt ? .on : .off
		artOpacitySlider.isEnabled = settings.showsArt
		artOpacitySlider.doubleValue = Double(settings.artOpacity)
		artOpacityLabel.stringValue = "\(Int((settings.artOpacity * 100).rounded())) %"
	}

	@objc func resetNotes() {
		PadSettings.shared.resetNotes()
	}

	/// Shows the current settings, which can also change through the menu bar or a pad's context menu.
	@objc func updateControls() {
		slotPopup.selectItem(at: PadSettings.shared.slot)
		showAppearance()
		layoutPopup.selectItem(at: PadSettings.shared.layoutIndex)
		let notes = PadSettings.shared.layout.notes
		let popups = noteGrid.arrangedSubviews.flatMap { $0.subviews }.compactMap { $0 as? NSPopUpButton }
		// Every layout has a different number of pads.
		if popups.count == notes.count {
			popups.forEach { $0.selectItem(withTag: Int(notes[$0.tag])) }
		} else {
			rebuildNoteGrid()
		}
	}

	@IBAction func changeOutput(_ sender: NSButton) {
		PadSettings.shared.sendsMidi = sender.state == .on
	}

	@IBAction func changeLayout(_ sender: NSPopUpButton) {
		PadSettings.shared.layoutIndex = sender.indexOfSelectedItem
	}

	@IBAction func changeSlot(_ sender: NSPopUpButton) {
		PadSettings.shared.slot = sender.indexOfSelectedItem
	}
}
