import AgentPetCore
import AppKit

/// The menu bar icon and its toggles. It only reports what was flipped, and the
/// controller decides what that means.
final class PetMenuBar: NSObject {
    static let hidePetsTitle = "Hide pets"
    static let showsPetsNeedingYouTitle = "Show pets that need you"
    static let opensAtLoginTitle = "Re-open after computer restarts"

    /// A pet coming up out of the ground: the top of the claude sprite above a line, eyes
    /// cut out so it reads on either menu bar.
    static let iconRows = [
        "................",
        "................",
        "................",
        ".....######.....",
        "...##########...",
        "..#####..#..##..",
        "..#####..#..##..",
        "..############..",
        "..############..",
        "...##########...",
        ".#############..",
        "##############..",
        "..############..",
        "################",
        "................",
        "................"
    ]

    private let statusItem: NSStatusItem
    private let hidePetsRow: PetMenuBarToggleRow
    private let showsPetsNeedingYouRow: PetMenuBarToggleRow
    private let showsPetsNeedingYouItem = NSMenuItem()
    private let opensAtLoginRow: PetMenuBarToggleRow

    init(
        settings: PetMenuBarSettings,
        hidePetsChanged: @escaping (Bool) -> Void,
        showsPetsNeedingYouChanged: @escaping (Bool) -> Void,
        opensAtLoginChanged: @escaping (Bool) -> Void
    ) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        hidePetsRow = PetMenuBarToggleRow(title: PetMenuBar.hidePetsTitle, isOn: settings.hidesPets, changed: hidePetsChanged)
        // A sub-setting of Hide pets: indented under it, and there only while it is on.
        showsPetsNeedingYouRow = PetMenuBarToggleRow(
            title: PetMenuBar.showsPetsNeedingYouTitle,
            isOn: settings.showsPetsNeedingYou,
            indent: 1,
            changed: showsPetsNeedingYouChanged
        )
        opensAtLoginRow = PetMenuBarToggleRow(title: PetMenuBar.opensAtLoginTitle, isOn: settings.opensAtLogin, changed: opensAtLoginChanged)
        super.init()
        statusItem.button?.image = PetMenuBar.iconImage()
        // A label, not a toolTip: macOS can leave a status item's tooltip stuck on screen.
        statusItem.button?.setAccessibilityLabel("Agent Pet")
        let menu = NSMenu()
        let hidePetsItem = NSMenuItem()
        hidePetsItem.view = hidePetsRow
        showsPetsNeedingYouItem.view = showsPetsNeedingYouRow
        let opensAtLoginItem = NSMenuItem()
        opensAtLoginItem.view = opensAtLoginRow
        for item in [hidePetsItem, showsPetsNeedingYouItem, opensAtLoginItem] {
            menu.addItem(item)
        }
        statusItem.menu = menu
        show(hidesPets: settings.hidesPets)
    }

    func show(hidesPets: Bool) {
        hidePetsRow.isOn = hidesPets
        showsPetsNeedingYouItem.isHidden = !hidesPets
        statusItem.button?.appearsDisabled = hidesPets
    }

    /// Whether the sub-setting's row is in the menu now; for tests.
    var showsPetsNeedingYouRowIsVisible: Bool {
        !showsPetsNeedingYouItem.isHidden
    }

    func remove() {
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    static func iconImage() -> NSImage {
        let rows = iconRows
        let side = CGFloat(rows.count)
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { _ in
            NSColor.black.setFill()
            for (rowIndex, row) in rows.enumerated() {
                for (columnIndex, character) in row.enumerated() where character == "#" {
                    NSRect(x: CGFloat(columnIndex), y: side - 1 - CGFloat(rowIndex), width: 1, height: 1).fill()
                }
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}

final class PetMenuBarToggleRow: NSView {
    private static let size = NSSize(width: 300, height: 30)
    private static let sidePadding: CGFloat = 14
    private static let indentWidth: CGFloat = 16

    private let toggle = NSSwitch()
    private let changed: (Bool) -> Void

    var isOn: Bool {
        get { toggle.state == .on }
        set { toggle.state = newValue ? .on : .off }
    }

    init(title: String, isOn: Bool, indent: Int = 0, changed: @escaping (Bool) -> Void) {
        self.changed = changed
        super.init(frame: NSRect(origin: .zero, size: PetMenuBarToggleRow.size))
        let label = NSTextField(labelWithString: title)
        label.font = NSFont.menuFont(ofSize: 0)
        label.translatesAutoresizingMaskIntoConstraints = false
        toggle.controlSize = .small
        toggle.state = isOn ? .on : .off
        toggle.target = self
        toggle.action = #selector(toggled)
        toggle.setAccessibilityLabel(title)
        toggle.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        addSubview(toggle)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: PetMenuBarToggleRow.size.width),
            heightAnchor.constraint(equalToConstant: PetMenuBarToggleRow.size.height),
            label.leadingAnchor.constraint(
                equalTo: leadingAnchor,
                constant: PetMenuBarToggleRow.sidePadding + CGFloat(indent) * PetMenuBarToggleRow.indentWidth
            ),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            toggle.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -PetMenuBarToggleRow.sidePadding),
            toggle.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        return nil
    }

    @objc private func toggled() {
        changed(isOn)
    }
}
