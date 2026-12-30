import AppKit
import Combine

@MainActor final class PlayerToolbar: NSObject, NSToolbarDelegate {
    private static let brand = NSToolbarItem.Identifier("ScarlettMac.Brand")
    private static let pages = NSToolbarItem.Identifier("ScarlettMac.Pages")
    private let app: Launcher
    private var observation: AnyCancellable?
    private lazy var group: NSToolbarItemGroup = {
        let pages = Page.allCases
        let item = NSToolbarItemGroup(itemIdentifier: Self.pages, titles: pages.map(\.rawValue),
                                      selectionMode: .selectOne, labels: nil, target: self, action: #selector(select(_:)))
        item.label = "Sections"
        item.controlRepresentation = .expanded
        item.visibilityPriority = .high
        #if compiler(>=6.4) && canImport(AppKit, _version: 2700)
        if #available(macOS 27, *) { item.role = .tabs }
        #endif
        for (index, page) in pages.enumerated() {
            item.subitems[index].toolTip = "\(page.rawValue)  ⌘\(index + 1)"
        }
        return item
    }()

    init(app: Launcher) {
        self.app = app
        super.init()
    }

    func attach(to window: NSWindow) {
        let bar = NSToolbar(identifier: "ScarlettMac.Player")
        bar.delegate = self
        bar.allowsDisplayModeCustomization = false
        bar.displayMode = .iconOnly
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .none
        window.toolbar = bar
        observation = app.$page.removeDuplicates().sink { [weak self, weak window] page in
            guard let self, let index = Page.allCases.firstIndex(of: page) else { return }
            window?.appearance = page == .home ? NSAppearance(named: .darkAqua) : nil
            if group.selectedIndex != index {
                group.selectedIndex = index
                window?.makeFirstResponder(nil)
            }
        }
    }

    @objc private func select(_ sender: NSToolbarItemGroup) {
        guard Page.allCases.indices.contains(sender.selectedIndex) else { return }
        app.page = Page.allCases[sender.selectedIndex]
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [Self.brand, .flexibleSpace, Self.pages]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        if id == Self.pages { return group }
        guard id == Self.brand else { return nil }
        let item = NSToolbarItem(itemIdentifier: id)
        item.label = "ScarlettMac"
        let label = NSTextField(labelWithString: item.label)
        label.font = .systemFont(ofSize: 16, weight: .bold)
        let logo = NSImageView(image: NSApp.applicationIconImage)
        logo.imageScaling = .scaleProportionallyUpOrDown
        logo.widthAnchor.constraint(equalToConstant: 36).isActive = true
        logo.heightAnchor.constraint(equalToConstant: 36).isActive = true
        let stack = NSStackView(views: [logo, label])
        stack.spacing = 6
        stack.alignment = .centerY
        item.view = stack
        item.isBordered = false
        return item
    }
}
