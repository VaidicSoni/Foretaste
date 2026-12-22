import SwiftUI
import TipKit

/// Points out "Who's eating?" the first time someone reaches the scan screen.
struct WhosEatingTip: Tip {
    var title: Text { Text("Not everyone eating?") }
    var message: Text? { Text("Choose who's at the table, add guests when hosting, or do a quick check for a friend.") }
    var image: Image? { Image(systemName: "person.2.badge.plus") }
}

/// Points out Read aloud on the first result.
struct ReadAloudTip: Tip {
    var title: Text { Text("Hear the result") }
    var message: Text? { Text("Foretaste can read everyone's result aloud — handy with your hands full.") }
    var image: Image? { Image(systemName: "speaker.wave.2.fill") }
}

/// Explains the highlight boxes on the photo.
struct HighlightTip: Tip {
    var title: Text { Text("See where it's printed") }
    var message: Text? { Text("Boxes mark the exact words on the label that matter, in any language.") }
    var image: Image? { Image(systemName: "viewfinder") }
}
