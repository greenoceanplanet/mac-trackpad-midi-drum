//
//  ViewController.swift
//  Magic Drumpad
//
//  Created by Damiaan on 18/06/17.
//  Copyright © 2017 Damiaan Dufaux. All rights reserved.
//

import Cocoa
import M5MultitouchSupport

let escape = "\u{1b}"

/// A pad whose context menu is off while the mouse is locked, because
/// playing with two fingers also counts as a secondary click.
class PadView: NSBox {
	weak var lockButton: NSButton?
	weak var nameLabel: NSTextField?
	weak var artView: PadArtView?
	
	override func menu(for event: NSEvent) -> NSMenu? {
		return lockButton?.state == .on ? nil : super.menu(for: event)
	}
}

class PadController: NSViewController {
	@IBOutlet weak var fingerView1: NSBox!
	@IBOutlet weak var fingerView2: NSBox!
	@IBOutlet weak var fingerView3: NSBox!
	@IBOutlet weak var fingerView4: NSBox!
	@IBOutlet weak var fingerView5: NSBox!
	/// The strip of controls above the pads.
	let bar = NSStackView()
	let barHeight: CGFloat = 36
	let slotControl = NSSegmentedControl()
	let layoutButton = NSPopUpButton(frame: .zero, pullsDown: true)
	let pinButton = NSButton()
	let unlockHint = NSTextField(labelWithString: "Press esc to unlock")
	
	/// One view per pad, in the order of `PadLayout.notes`.
	var padViews = [PadView]()
	/// The player each finger started. Only used on the touch thread.
	var playing = [Int32: Player]()
	@IBOutlet weak var lockButton: NSButton!
	
	var touchListener: M5MultitouchListener?
	var fingerSize: CGFloat = 25
	var fingerViews: Set<NSBox>!
	var visibleFingers = [Int32: NSBox]()
	let hitAnimation = CABasicAnimation()
	let hardHitAnimation = CABasicAnimation()
	
	override func viewDidLoad() {
		super.viewDidLoad()
		fingerViews = [fingerView1, fingerView2, fingerView3, fingerView4, fingerView5]

		hitAnimation.fromValue = #colorLiteral(red: 0, green: 0.2220619044, blue: 0.4813616071, alpha: 0.3024042694).cgColor
		hitAnimation.toValue = CGColor(gray: 0.5, alpha: 0)
		hitAnimation.duration = 0.2
		hardHitAnimation.fromValue = #colorLiteral(red: 0.7373046875, green: 0, blue: 0, alpha: 0.5850022007).cgColor
		hardHitAnimation.toValue = NSColor.quaternaryLabelColor.cgColor
		hardHitAnimation.duration = 0.2
		
		view.acceptsTouchEvents = true
		view.wantsRestingTouches = true
		view.pressureConfiguration = NSPressureConfiguration(pressureBehavior: .primaryClick)
		
		buildBar()
		rebuildPads()
		addSlotMenu()
		NotificationCenter.default.addObserver(self, selector: #selector(rebuildPads), name: PadSettings.layoutDidChange, object: nil)
		NotificationCenter.default.addObserver(self, selector: #selector(updateAppearance), name: PadSettings.appearanceDidChange, object: nil)
		touchListener = M5MultitouchManager.shared()?.addListener(callback: touchHandler)
	}
	
	override func viewDidLayout() {
		super.viewDidLayout()
		layoutPads()
	}
	
	@objc func rebuildPads() {
		padViews.forEach { $0.removeFromSuperview() }
		padViews = PadSettings.shared.layout.notes.enumerated().map { index, note in
			let box = PadView()
			box.lockButton = lockButton
			box.menu = noteMenu(forPad: index, selected: note)
			box.boxType = .custom
			box.borderWidth = 0
			box.cornerRadius = 3
			box.fillColor = .quaternaryLabelColor
			box.wantsLayer = true
			
			if let artView = PadArtView(note: note) {
				artView.translatesAutoresizingMaskIntoConstraints = false
				// The image must not keep the pad from shrinking.
				for axis in [NSLayoutConstraint.Orientation.horizontal, .vertical] {
					artView.setContentCompressionResistancePriority(.defaultLow, for: axis)
					artView.setContentHuggingPriority(.defaultLow, for: axis)
				}
				box.addSubview(artView)
				box.artView = artView
				NSLayoutConstraint.activate([
					artView.centerXAnchor.constraint(equalTo: box.centerXAnchor),
					artView.centerYAnchor.constraint(equalTo: box.centerYAnchor),
					artView.widthAnchor.constraint(equalTo: box.widthAnchor, multiplier: 0.5),
					artView.heightAnchor.constraint(equalTo: box.heightAnchor, multiplier: 0.5)
				])
			}
			
			let label = NSTextField(labelWithString: PadLayout.noteNames[note] ?? "\(note)")
			box.nameLabel = label
			label.lineBreakMode = .byTruncatingTail
			label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
			label.textColor = .secondaryLabelColor
			label.translatesAutoresizingMaskIntoConstraints = false
			box.addSubview(label)
			NSLayoutConstraint.activate([
				label.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 8),
				label.trailingAnchor.constraint(lessThanOrEqualTo: box.trailingAnchor, constant: -4),
				label.topAnchor.constraint(equalTo: box.topAnchor, constant: 6)
			])
			
			view.addSubview(box, positioned: .below, relativeTo: nil)
			return box
		}
		updateAppearance()
		layoutPads()
		updateTitle()
	}
	
	override func viewWillAppear() {
		super.viewWillAppear()
		updateTitle()
		if !savesWindowFrame {
			restoreWindowFrame()
		}
		updatePin()
	}
	
	@objc func togglePin(_ sender: NSButton) {
		PadSettings.shared.alwaysOnTop = sender.state == .on
		updatePin()
	}
	
	func updatePin() {
		let pinned = PadSettings.shared.alwaysOnTop
		pinButton.state = pinned ? .on : .off
		pinButton.image = icon(pinned ? "pin.fill" : "pin", "Always on top")
		pinButton.toolTip = pinned ? "Always on top: on" : "Always on top: off"
		view.window?.level = PadSettings.shared.windowLevel
		// Keep an open settings window from ending up behind this one.
		for window in NSApp.windows where window.contentViewController is SettingsController {
			window.level = PadSettings.shared.windowLevel
		}
	}
	
	override func viewDidAppear() {
		super.viewDidAppear()
		guard !savesWindowFrame, let window = view.window else { return }
		savesWindowFrame = true
		// Showing the window can move it to the active screen, so put it back before saving starts.
		restoreWindowFrame()
		for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification] {
			NotificationCenter.default.addObserver(self, selector: #selector(saveWindowFrame), name: name, object: window)
		}
	}
	
	var savesWindowFrame = false
	
	@objc func saveWindowFrame() {
		guard let window = view.window, !window.styleMask.contains(.fullScreen) else { return }
		PadSettings.shared.windowFrame = window.frame
	}
	
	/// Gives the window its last size and position. AppKit's own frame autosave
	/// is not used because it moves the window to whichever screen is active.
	func restoreWindowFrame() {
		guard let window = view.window, let frame = PadSettings.shared.windowFrame else { return }
		window.setFrame(frame, display: true)
		// The title bar must be reachable, even if the screen it was on is gone.
		let titleBar = CGRect(x: frame.minX, y: frame.maxY - 30, width: frame.width, height: 30)
		let isReachable = NSScreen.screens.contains {
			let visible = $0.visibleFrame.intersection(titleBar)
			return visible.width >= 100 && visible.height >= 15
		}
		if !isReachable {
			window.center()
		}
	}
	
	func updateTitle() {
		let settings = PadSettings.shared
		view.window?.title = "Trackpad MIDI Drum – Slot \(settings.slot + 1)"
		slotControl.selectedSegment = settings.slot
		for item in layoutButton.itemArray.dropFirst() {
			item.state = item.tag == settings.layoutIndex ? .on : .off
		}
	}
	
	func buildBar() {
		slotControl.segmentCount = PadSettings.slotCount
		for slot in 0..<PadSettings.slotCount {
			slotControl.setLabel("\(slot + 1)", forSegment: slot)
			slotControl.setToolTip("Slot \(slot + 1) (⌘\(slot + 1))", forSegment: slot)
		}
		slotControl.target = self
		slotControl.action = #selector(selectSlot)
		
		// The first item of a pull-down button is its face.
		layoutButton.addItem(withTitle: "")
		layoutButton.item(at: 0)?.image = icon("square.grid.3x3", "Number of pads")
		for (index, layout) in PadLayout.all.enumerated() {
			layoutButton.addItem(withTitle: layout.name)
			layoutButton.lastItem?.tag = index
		}
		layoutButton.imagePosition = .imageOnly
		layoutButton.toolTip = "Number of pads"
		layoutButton.target = self
		layoutButton.action = #selector(selectLayout)
		
		lockButton.setButtonType(.pushOnPushOff)
		lockButton.bezelStyle = .texturedRounded
		lockButton.imagePosition = .imageOnly
		showLock(false)
		
		pinButton.setButtonType(.pushOnPushOff)
		pinButton.bezelStyle = .texturedRounded
		pinButton.imagePosition = .imageOnly
		pinButton.target = self
		pinButton.action = #selector(togglePin)
		
		let settingsButton = NSButton(image: icon("gearshape", "Settings"), target: self, action: #selector(openSettings))
		settingsButton.bezelStyle = .texturedRounded
		settingsButton.toolTip = "Settings (⌘,)"
		
		unlockHint.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
		unlockHint.textColor = .secondaryLabelColor
		
		bar.setViews([slotControl, layoutButton], in: .leading)
		bar.setViews([unlockHint, pinButton, lockButton, settingsButton], in: .trailing)
		bar.translatesAutoresizingMaskIntoConstraints = false
		view.addSubview(bar)
		NSLayoutConstraint.activate([
			bar.topAnchor.constraint(equalTo: view.topAnchor),
			bar.heightAnchor.constraint(equalToConstant: barHeight),
			bar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
			bar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8)
		])
	}
	
	func icon(_ symbol: String, _ description: String) -> NSImage {
		return NSImage(systemSymbolName: symbol, accessibilityDescription: description) ?? NSImage()
	}
	
	func showLock(_ locked: Bool) {
		lockButton.image = locked ? icon("lock.fill", "Unlock mouse") : icon("lock.open", "Lock mouse")
		lockButton.toolTip = locked ? "Unlock mouse (esc)" : "Lock mouse while playing"
		lockButton.keyEquivalent = locked ? escape : ""
		unlockHint.isHidden = !locked
	}
	
	@objc func selectSlot(_ sender: NSSegmentedControl) {
		PadSettings.shared.slot = sender.selectedSegment
	}
	
	@objc func selectLayout(_ sender: NSPopUpButton) {
		guard let item = sender.selectedItem, sender.indexOfSelectedItem > 0 else { return }
		PadSettings.shared.layoutIndex = item.tag
	}
	
	/// Opens the same window as the Preferences menu item.
	@objc func openSettings() {
		for menu in NSApp.mainMenu?.items.compactMap({ $0.submenu }) ?? [] {
			if let index = menu.items.firstIndex(where: { $0.keyEquivalent == "," }) {
				menu.performActionForItem(at: index)
				return
			}
		}
	}
	
	/// Adds a menu that switches slots with Command-1 and up.
	func addSlotMenu() {
		guard let mainMenu = NSApp.mainMenu else { return }
		let menu = NSMenu(title: "Slot")
		for slot in 0..<PadSettings.slotCount {
			let item = menu.addItem(withTitle: "Slot \(slot + 1)", action: #selector(changeSlot), keyEquivalent: "\(slot + 1)")
			item.target = self
			item.tag = slot
		}
		let menuItem = NSMenuItem(title: "Slot", action: nil, keyEquivalent: "")
		menuItem.submenu = menu
		// Keep the Window and Help menus last.
		mainMenu.insertItem(menuItem, at: max(0, mainMenu.numberOfItems - 2))
	}
	
	@objc func changeSlot(_ sender: NSMenuItem) {
		PadSettings.shared.slot = sender.tag
	}
	
	func noteMenu(forPad index: Int, selected: UInt8) -> NSMenu {
		let menu = NSMenu()
		for (note, title) in PadLayout.noteChoices {
			let item = menu.addItem(withTitle: title, action: #selector(changeNote), keyEquivalent: "")
			item.target = self
			item.tag = Int(note)
			item.representedObject = index
			item.state = note == selected ? .on : .off
		}
		return menu
	}
	
	@objc func changeNote(_ sender: NSMenuItem) {
		guard let index = sender.representedObject as? Int else { return }
		PadSettings.shared.setNote(UInt8(sender.tag), forPad: index)
	}
	
	/// Applies the name size and the visibility of the drawings.
	@objc func updateAppearance() {
		let settings = PadSettings.shared
		for pad in padViews {
			pad.nameLabel?.font = .systemFont(ofSize: settings.nameSize, weight: .medium)
			pad.artView?.isHidden = !settings.showsArt
			pad.artView?.alphaValue = settings.artOpacity
		}
	}
	
	func layoutPads() {
		let gap: CGFloat = 4
		let rows = PadSettings.shared.layout.rows
		let height = (view.bounds.height - barHeight - gap) / CGFloat(rows.count)
		var pads = padViews.makeIterator()
		for (rowIndex, row) in rows.enumerated() {
			let width = (view.bounds.width - gap) / CGFloat(row.count)
			for column in row.indices {
				pads.next()?.frame = CGRect(
					x: gap + CGFloat(column) * width,
					y: gap + CGFloat(rowIndex) * height,
					width: width - gap,
					height: height - gap
				)
			}
		}
	}
	
	func touchHandler(event: M5MultitouchEvent?) {
		for object in event!.touches {
			let touch = object as! M5MultitouchTouch
			switch touch.state {
				case .making: touchBegan(touch: touch)
				case .touching: DispatchQueue.main.async{ self.touchMoved(touch: touch) }
				case .breaking, .leaving: touchEnded(touch: touch)
				default: break
			}
		}
	}
	
	func touchBegan(touch: M5MultitouchTouch) {
		let size = min(touch.size, 2.5) / 2.5
		let pad = PadSettings.shared.pad(x: touch.posX, y: touch.posY)
		playing.removeValue(forKey: touch.identifier)?.stop()
		pad.player.play(velocity: size)
		playing[touch.identifier] = pad.player
		
		DispatchQueue.main.async {
			let x = (self.view.frame.width - self.fingerSize) * CGFloat(touch.posX)
			let y = (self.view.frame.height - self.barHeight - self.fingerSize) * CGFloat(touch.posY)
			if self.padViews.indices.contains(pad.index) {
				self.padViews[pad.index].layer?.add(size>0.8 ? self.hardHitAnimation:self.hitAnimation, forKey: "backgroundColor")
			}
			
			if let fingerView = self.fingerViews.subtracting(self.visibleFingers.values).first {
				self.visibleFingers[touch.identifier] = fingerView
				fingerView.isTransparent = false
				
				fingerView.frame.origin.x = x
				fingerView.frame.origin.y = y
			}
		}
	}
	
	func touchMoved(touch: M5MultitouchTouch) {
		if let fingerView = visibleFingers[touch.identifier] {
			fingerView.frame.origin.x = (view.frame.width - fingerSize) * CGFloat(touch.posX)
			fingerView.frame.origin.y = (view.frame.height - barHeight - fingerSize) * CGFloat(touch.posY)
		}
	}
	
	func touchEnded(touch: M5MultitouchTouch) {
		// Stop the pad that was hit, even if the finger slid onto another one.
		playing.removeValue(forKey: touch.identifier)?.stop()
		DispatchQueue.main.async {
			if let box = self.visibleFingers.removeValue(forKey: touch.identifier) {
				self.hide(fingerBox: box)
			}
		}
	}
	
	func hide(fingerBox: NSBox) {
		fingerBox.isTransparent = true
	}
	
	@IBAction func lockMouse(_ sender: NSButton) {
		if sender.state == NSControl.StateValue.on {
			lockMouse()
		} else {
			unlockMouse()
		}
	}
	
	var mousePosition = CGPoint.zero
	
	func lockMouse() {
		CGDisplayHideCursor(.init(0))
		CGAssociateMouseAndMouseCursorPosition(0)
		mousePosition = view.window?.convertToGlobal( NSEvent.mouseLocation ) ?? .zero
		// Rest on the pads, where clicks made while playing do nothing.
		let padArea = CGRect(x: 0, y: 0, width: view.bounds.width, height: view.bounds.height - barHeight)
		if let window = view.window,
			let point = window.convertToGlobal(window.convertPoint(toScreen: view.convert(CGPoint(x: padArea.midX, y: padArea.midY), to: nil))) {
			CGWarpMouseCursorPosition(point)
		}
		showLock(true)
	}
	
	func unlockMouse() {
		CGWarpMouseCursorPosition(mousePosition)
		CGDisplayShowCursor(.init(0))
		CGAssociateMouseAndMouseCursorPosition(1)
		showLock(false)
	}
	
	deinit {
		M5MultitouchManager.shared()?.remove(touchListener)
	}
}

extension NSWindow {
	func convertToGlobal(_ point: CGPoint) -> CGPoint? {
		// Global coordinates start at the top of the primary screen, whichever screen the window is on.
		if let screen = NSScreen.screens.first {
			return CGPoint(
				x: point.x,
				y: screen.frame.maxY - point.y
			)
		} else {
			return nil
		}
	}
}

func +(left: CGPoint, right: (x: CGFloat, y: CGFloat)) -> CGPoint {
	return CGPoint(
		x: left.x + right.x,
		y: left.y + right.y
	)
}

extension PadController: NSMenuItemValidation {
	func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
		if menuItem.action == #selector(changeSlot) {
			menuItem.state = menuItem.tag == PadSettings.shared.slot ? .on : .off
		}
		return true
	}
}
