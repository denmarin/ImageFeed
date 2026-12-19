import UIKit

final class TabBarController: UITabBarController {
    private let isPreview: Bool

    init(isPreview: Bool) {
        self.isPreview = isPreview
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        isPreview = false
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let storyboard = UIStoryboard(name: "Main", bundle: .main)
        guard let feed = storyboard.instantiateViewController(
            withIdentifier: "ImagesListViewController"
        ) as? ImagesListViewController else {
            assertionFailure("Failed to instantiate ImagesListViewController")
            return
        }

        let history = RecentLikes(username: isPreview ? nil : ProfileService.shared.profile?.username)
        let service: ImagesListServiceProtocol = isPreview ? PreviewImagesListService() : ImagesListService.shared
        feed.configure(ImagesListPresenter(imagesListService: service, recentLikes: history))
        feed.tabBarItem.accessibilityIdentifier = "feedTab"
        feed.tabBarItem.accessibilityLabel = "Лента"

        let profile = ProfileViewController()
        profile.configure(ProfilePresenter(recentLikes: history, isPreview: isPreview))
        profile.tabBarItem = UITabBarItem(title: nil, image: UIImage(resource: .tabProfileActive), tag: 1)
        profile.tabBarItem.accessibilityIdentifier = "profileTab"
        profile.tabBarItem.accessibilityLabel = "Профиль"
        profile.tabBarItem.imageInsets = UIEdgeInsets(top: 6, left: 0, bottom: -6, right: 0)

        tabBar.tintColor = .ypWhite
        if isPreview {
            viewControllers = [feed, profile].map { controller in
                controller.navigationItem.title = controller === feed ? "Деморежим" : "Профиль"
                controller.navigationItem.rightBarButtonItem = UIBarButtonItem(
                    systemItem: .close, primaryAction: UIAction { [weak self] _ in
                        self?.dismiss(animated: true)
                    }
                )
                let navigation = UINavigationController(rootViewController: controller)
                navigation.tabBarItem = controller.tabBarItem
                return navigation
            }
        } else {
            viewControllers = [feed, profile]
        }
    }
}
