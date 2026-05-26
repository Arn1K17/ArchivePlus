import UIKit

final class MainTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.setNavigationBarHidden(true, animated: false)
        tabBar.tintColor = .archiveBlue
        setupTabs()
    }

    private func setupTabs() {
        let room = UINavigationController(rootViewController: ReadingRoomViewController())
        room.tabBarItem = UITabBarItem(title: L.s("room.title"),
            image: UIImage(systemName: "books.vertical"),
            selectedImage: UIImage(systemName: "books.vertical.fill"))

        let bookings = UINavigationController(rootViewController: BookingsViewController())
        bookings.tabBarItem = UITabBarItem(title: L.s("bookings.title"),
            image: UIImage(systemName: "calendar"),
            selectedImage: UIImage(systemName: "calendar.badge.checkmark"))

        let profile = UINavigationController(rootViewController: ProfileViewController())
        profile.tabBarItem = UITabBarItem(title: L.s("profile.title"),
            image: UIImage(systemName: "person"),
            selectedImage: UIImage(systemName: "person.fill"))

        viewControllers = [room, bookings, profile]
    }

    func updateTitles() {
        viewControllers?[0].tabBarItem.title = L.s("room.title")
        viewControllers?[1].tabBarItem.title = L.s("bookings.title")
        viewControllers?[2].tabBarItem.title = L.s("profile.title")
    }
}
