import UIKit
import Kingfisher

protocol ProfileViewProtocol: AnyObject {
    func show(name: String, login: String, bio: String)
    func setAvatar(url: URL?)
    func showRecentLikes(_ photos: [Photo])
}

protocol ProfilePresenterProtocol: AnyObject {
    var view: ProfileViewProtocol? { get set }
    var isPreview: Bool { get }
    func viewDidLoad()
    func viewWillAppear()
    func didTapLogout() async
}

final class ProfileViewController: UIViewController, ProfileViewProtocol {
    private let avatar = UIImageView(image: UIImage(resource: .profilePic))
    private let nameLabel = UILabel()
    private let nicknameLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let grid = UIStackView()
    private let emptyState = UIStackView()
    private let countLabel = UILabel()
    private var presenter: ProfilePresenterProtocol?

    func configure(_ presenter: ProfilePresenterProtocol) {
        self.presenter = presenter
        presenter.view = self
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .ypBlack
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)

        let divider = UIView()
        divider.backgroundColor = .ypWhite.withAlphaComponent(0.12)
        let heading = makeLikesHeading()
        let content = UIStackView(arrangedSubviews: [
            makeProfileHeader(), divider, heading, grid, emptyState
        ])
        content.axis = .vertical
        content.spacing = 20
        content.setCustomSpacing(14, after: heading)
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)
        grid.axis = .vertical
        grid.spacing = 6
        configureEmptyState()

        let guide = scroll.contentLayoutGuide
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            content.topAnchor.constraint(equalTo: guide.topAnchor, constant: 24),
            content.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -24),
            content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32),
            divider.heightAnchor.constraint(equalToConstant: 1)
        ])
        presenter?.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        presenter?.viewWillAppear()
    }

    func show(name: String, login: String, bio: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        nameLabel.text = name.isEmpty ? "Профиль" : name
        nicknameLabel.text = login
        nicknameLabel.isHidden = login.isEmpty || login == "@"
        descriptionLabel.text = bio
        descriptionLabel.isHidden = bio.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func setAvatar(url: URL?) {
        avatar.kf.setImage(with: url, placeholder: UIImage(resource: .profilePic))
    }

    private func makeProfileHeader() -> UIView {
        avatar.contentMode = .scaleAspectFill
        avatar.clipsToBounds = true
        avatar.layer.cornerRadius = 35
        avatar.widthAnchor.constraint(equalToConstant: 70).isActive = true
        avatar.heightAnchor.constraint(equalToConstant: 70).isActive = true

        nameLabel.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .boldSystemFont(ofSize: 23))
        nameLabel.textColor = .ypWhite
        nameLabel.text = "Профиль"
        nameLabel.accessibilityIdentifier = "profileNameLabel"
        nicknameLabel.font = .preferredFont(forTextStyle: .subheadline)
        nicknameLabel.textColor = .ypGray
        nicknameLabel.accessibilityIdentifier = "profileUsernameLabel"
        descriptionLabel.font = .preferredFont(forTextStyle: .subheadline)
        descriptionLabel.textColor = .ypWhite
        descriptionLabel.accessibilityIdentifier = "profileBioLabel"

        for label in [nameLabel, nicknameLabel, descriptionLabel] {
            label.adjustsFontForContentSizeCategory = true
            label.numberOfLines = 0
        }

        let identity = UIStackView(arrangedSubviews: [nameLabel, nicknameLabel])
        identity.axis = .vertical
        identity.spacing = 4
        let row = UIStackView(arrangedSubviews: [avatar, identity])
        row.alignment = .center
        row.spacing = 14
        if presenter?.isPreview == true {
            avatar.image = UIImage(systemName: "person.crop.circle.fill")
            avatar.tintColor = .ypGray
        } else {
            let logout = UIButton(type: .custom)
            logout.setImage(UIImage(named: "Exit"), for: .normal)
            logout.accessibilityIdentifier = "profileLogoutButton"
            logout.accessibilityLabel = "Выйти"
            logout.widthAnchor.constraint(equalToConstant: 44).isActive = true
            logout.heightAnchor.constraint(equalToConstant: 44).isActive = true
            logout.addAction(UIAction { [weak self] _ in self?.confirmLogout() }, for: .touchUpInside)
            row.addArrangedSubview(logout)
        }
        let header = UIStackView(arrangedSubviews: [row, descriptionLabel])
        header.axis = .vertical
        header.spacing = 14
        return header
    }

    private func makeLikesHeading() -> UIView {
        let title = UILabel()
        title.text = "Недавние лайки"
        title.font = .preferredFont(forTextStyle: .headline)
        title.adjustsFontForContentSizeCategory = true
        title.textColor = .ypWhite
        title.numberOfLines = 0
        title.accessibilityTraits = .header
        countLabel.font = .preferredFont(forTextStyle: .subheadline)
        countLabel.textColor = .ypGray
        countLabel.textAlignment = .right
        let heading = UIStackView(arrangedSubviews: [title, countLabel])
        heading.spacing = 8
        return heading
    }

    private func configureEmptyState() {
        let heart = UIImageView(image: UIImage(systemName: "heart", withConfiguration:
            UIImage.SymbolConfiguration(pointSize: 38, weight: .medium)))
        heart.tintColor = .systemPink
        let hint = UILabel()
        hint.text = "Нажмите на сердечко в ленте,\nчтобы сохранить фото здесь."
        hint.font = .preferredFont(forTextStyle: .body)
        hint.adjustsFontForContentSizeCategory = true
        hint.textColor = .ypGray
        hint.numberOfLines = 0
        hint.textAlignment = .center

        var config = UIButton.Configuration.filled()
        config.title = "Открыть ленту"
        config.baseForegroundColor = .ypBlack
        config.baseBackgroundColor = .ypWhite
        config.cornerStyle = .capsule
        config.buttonSize = .large
        let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
            self?.tabBarController?.selectedIndex = 0
        })
        button.accessibilityIdentifier = "openFeed"
        emptyState.axis = .vertical
        emptyState.spacing = 16
        emptyState.alignment = .center
        emptyState.isLayoutMarginsRelativeArrangement = true
        emptyState.directionalLayoutMargins.top = 44
        [heart, hint, button].forEach(emptyState.addArrangedSubview)
    }

    func showRecentLikes(_ photos: [Photo]) {
        grid.arrangedSubviews.forEach { $0.removeFromSuperview() }
        grid.isHidden = photos.isEmpty
        emptyState.isHidden = !photos.isEmpty
        countLabel.text = photos.isEmpty ? nil : String(photos.count)

        let columns = min(3, photos.count)
        guard columns > 0 else { return }
        for start in stride(from: 0, to: photos.count, by: columns) {
            let row = UIStackView()
            row.spacing = grid.spacing
            row.distribution = .fillEqually
            for index in start..<(start + columns) {
                if index < photos.count {
                    row.addArrangedSubview(makeThumbnail(photos[index]))
                } else {
                    row.addArrangedSubview(UIView())
                }
            }
            grid.addArrangedSubview(row)
            row.heightAnchor.constraint(
                equalTo: row.arrangedSubviews[0].widthAnchor,
                multiplier: columns == 1 ? 0.68 : 1
            ).isActive = true
        }
    }

    private func makeThumbnail(_ photo: Photo) -> UIButton {
        let button = UIButton(type: .custom)
        button.clipsToBounds = true
        button.layer.cornerRadius = 12
        button.backgroundColor = .ypGray.withAlphaComponent(0.15)
        button.accessibilityLabel = photo.welcomeDescription ?? "Открыть фотографию"
        button.accessibilityIdentifier = "likedPhoto.\(photo.id)"
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.frame = button.bounds
        imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        imageView.isUserInteractionEnabled = false
        button.addSubview(imageView)
        if let name = photo.assetName {
            imageView.image = UIImage(named: name)
        } else if let url = photo.regularImageURL ?? photo.thumbImageURL {
            imageView.kf.setImage(with: URL(string: url), placeholder: UIImage(named: "imagesListPlaceholder"))
        }
        button.addAction(UIAction { [weak self] _ in self?.openPhoto(photo) }, for: .touchUpInside)
        return button
    }

    private func openPhoto(_ photo: Photo) {
        let storyboard = UIStoryboard(name: "Main", bundle: .main)
        guard let detail = storyboard.instantiateViewController(
            withIdentifier: "SingleImageViewController"
        ) as? SingleImageViewController else { return }
        if let name = photo.assetName {
            detail.image = UIImage(named: name)
        } else if let url = photo.largeImageURL ?? photo.regularImageURL ?? photo.thumbImageURL {
            detail.imageURL = URL(string: url)
        }
        present(detail, animated: true)
    }

    private func confirmLogout() {
        let alert = UIAlertController(title: "Выйти из аккаунта?", message: nil, preferredStyle: .alert)
        alert.view.accessibilityIdentifier = "logoutAlert"
        let yes = UIAlertAction(title: "Выйти", style: .destructive) { [weak self] _ in
            Task { await self?.presenter?.didTapLogout() }
        }
        yes.accessibilityIdentifier = "logoutAlertYesButton"
        let no = UIAlertAction(title: "Отмена", style: .cancel)
        no.accessibilityIdentifier = "logoutAlertNoButton"
        alert.addAction(yes)
        alert.addAction(no)
        present(alert, animated: true)
    }
}
