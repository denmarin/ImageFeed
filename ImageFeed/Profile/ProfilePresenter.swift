import Combine
import Foundation

final class ProfilePresenter: ProfilePresenterProtocol {
    weak var view: ProfileViewProtocol?
    let isPreview: Bool

    private let profileService: ProfileServiceProtocol
    private let profileImageService: ProfileImageServiceProtocol
    private let logoutService: ProfileLogoutServiceProtocol
    private let recentLikes: RecentLikes
    private var subscriptions = Set<AnyCancellable>()

    init(
        profileService: ProfileServiceProtocol = ProfileService.shared,
        profileImageService: ProfileImageServiceProtocol = ProfileImageService.shared,
        logoutService: ProfileLogoutServiceProtocol = ProfileLogoutService.shared,
        recentLikes: RecentLikes = RecentLikes(),
        isPreview: Bool = false
    ) {
        self.profileService = profileService
        self.profileImageService = profileImageService
        self.logoutService = logoutService
        self.recentLikes = recentLikes
        self.isPreview = isPreview
    }

    func viewDidLoad() {
        recentLikes.$photos
            .sink { [weak self] photos in self?.view?.showRecentLikes(photos) }
            .store(in: &subscriptions)

        guard !isPreview else {
            view?.show(name: "Гость", login: "", bio: "Лайки сохраняются до закрытия деморежима.")
            return
        }
        NotificationCenter.default.publisher(for: ProfileImageService.didChangeNotification)
            .sink { [weak self] _ in self?.updateAvatar() }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: ProfileService.didChangeNotification)
            .sink { [weak self] _ in self?.updateProfile() }
            .store(in: &subscriptions)
        updateProfile()
        updateAvatar()
    }

    func viewWillAppear() {
        guard !isPreview else { return }
        updateProfile()
    }

    func didTapLogout() async {
        guard !isPreview else { return }
        await logoutService.logout()
    }

    private func updateProfile() {
        guard let profile = profileService.profile else { return }
        view?.show(name: profile.name, login: profile.loginName, bio: profile.bio)
    }

    private func updateAvatar() {
        view?.setAvatar(url: profileImageService.avatarURL.flatMap(URL.init(string:)))
    }
}
