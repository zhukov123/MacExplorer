import Foundation

struct SidebarItem {
    let title: String
    let url: URL?
    let children: [SidebarItem]

    init(title: String, url: URL?, children: [SidebarItem] = []) {
        self.title = title
        self.url = url
        self.children = children
    }
}
