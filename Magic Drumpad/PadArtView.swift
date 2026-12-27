//
//  PadArtView.swift
//  Magic Drumpad
//

import Cocoa

/// Shows a drawing of the drum in the middle of a pad. Clicks go through to the pad.
/// The drawings are based on Qlementine Icons by Olivier Cléro (MIT License).
class PadArtView: NSImageView {
	/// Returns nil for sounds without a drawing.
	convenience init?(note: UInt8) {
		guard let name = PadArtView.imageName(for: note), let image = NSImage(named: name) else { return nil }
		self.init(frame: .zero)
		self.image = image
		imageScaling = .scaleProportionallyUpOrDown
		contentTintColor = .labelColor
	}

	static func imageName(for note: UInt8) -> String? {
		switch note {
			case 35, 36: return "pad-kick"
			case 38, 40: return "pad-snare"
			case 41, 43, 45, 47, 48, 50: return "pad-tom"
			case 42, 44: return "pad-hat-closed"
			case 46: return "pad-hat-open"
			case 49, 51, 52, 53, 55, 57, 59: return "pad-cymbal"
			case 56: return "pad-cowbell"
			case 37, 75: return "pad-sticks"
			case 39: return "pad-clap"
			case 54: return "pad-tambourine"
			case 60...64: return "pad-bongos"
			case 69, 70: return "pad-shakers"
			default: return nil
		}
	}

	override func hitTest(_ point: NSPoint) -> NSView? {
		return nil
	}
}
