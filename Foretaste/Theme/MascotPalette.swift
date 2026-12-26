import SwiftUI

/// The pot mascot's colours for one theme. They match that theme's
/// alternate app icon (same recolouring), so the pot on screen and the pot
/// on the Home Screen always agree.
nonisolated struct MascotPalette: Equatable, Sendable {
    var potTop: UInt32
    var potBottom: UInt32
    var lidTop: UInt32
    var lidBottom: UInt32
    var lidRim: UInt32
    /// Pot rim and lid knob.
    var rim: UInt32
    var handle: UInt32

    static let garden = MascotPalette(potTop: 0x43D683, potBottom: 0x138048, lidTop: 0x7BEBAA, lidBottom: 0x26A060,
                                      lidRim: 0x1E8E52, rim: 0x0F6F3B, handle: 0x11683A)
    static let citrus = MascotPalette(potTop: 0xFFA03E, potBottom: 0xB75D00, lidTop: 0xFFC68B, lidBottom: 0xEA7700,
                                      lidRim: 0xD06A00, rim: 0xA25200, handle: 0x9D5000)
    static let ocean = MascotPalette(potTop: 0x438FD6, potBottom: 0x134C80, lidTop: 0x7BB5EB, lidBottom: 0x2665A0,
                                     lidRim: 0x1E588E, rim: 0x0F416F, handle: 0x113E68)
    static let berry = MascotPalette(potTop: 0xCB4EA0, potBottom: 0x781B58, lidTop: 0xE383C2, lidBottom: 0x972F74,
                                     lidRim: 0x862665, rim: 0x68164C, handle: 0x611848)
    static let graphite = MascotPalette(potTop: 0x88918C, potBottom: 0x474C49, lidTop: 0xB0B6B3, lidBottom: 0x5F6763,
                                        lidRim: 0x535956, rim: 0x3C423F, handle: 0x3A3F3C)
}
