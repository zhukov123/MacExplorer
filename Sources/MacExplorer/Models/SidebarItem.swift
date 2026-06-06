import Foundation

struct SidebarItem {
    let title: String
    let url: URL?
    let children: [SidebarItem]
    let networkLocation: NetworkLocation?

    init(title: String, url: URL?, children: [SidebarItem] = [], networkLocation: NetworkLocation? = nil) {
        self.title = title
        self.url = url
        self.children = children
        self.networkLocation = networkLocation
    }
}
