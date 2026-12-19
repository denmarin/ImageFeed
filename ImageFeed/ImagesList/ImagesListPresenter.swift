//
//  ImagesListPresenter.swift
//  ImageFeed
//
//  Created by Yury Semenyushkin on 03.01.26.

import UIKit
import Foundation
import Kingfisher

protocol ImagesListPresenterProtocol: AnyObject {
    var view: ImagesListViewProtocol? { get set }
    var numberOfRows: Int { get }
    func viewDidLoad()
    func willDisplayCell(at indexPath: IndexPath)
    func configureCell(_ cell: ImagesListCell, at indexPath: IndexPath)
    func cellHeight(for tableView: UITableView, at indexPath: IndexPath) -> CGFloat
    func didTapLike(at indexPath: IndexPath)
    func imageURLForDetails(at indexPath: IndexPath) -> URL?
}

final class ImagesListPresenter: ImagesListPresenterProtocol {
    weak var view: ImagesListViewProtocol?

    private let imagesListService: ImagesListServiceProtocol
    private let recentLikes: RecentLikes
    private let hud: ProgressHUDProviding
    private var isLoading = false
    private var pendingLikes = Set<String>()
    private let helper = ImagesListHelper()

    init(
        imagesListService: ImagesListServiceProtocol = ImagesListService.shared,
        hud: ProgressHUDProviding = LiveProgressHUD(),
        recentLikes: RecentLikes = RecentLikes()
    ) {
        self.recentLikes = recentLikes
        self.imagesListService = imagesListService
        self.hud = hud
    }

    var numberOfRows: Int { imagesListService.photos.count }

    func viewDidLoad() {
        if numberOfRows == 0 { loadNextPage() }
    }

    func willDisplayCell(at indexPath: IndexPath) {
        if indexPath.row + 1 == numberOfRows { loadNextPage() }
    }

    private func loadNextPage() {
        guard !isLoading else { return }
        isLoading = true
        let oldCount = numberOfRows
        view?.showPageLoading()
        Task { [weak self] in
            guard let self else { return }
            do {
                try await imagesListService.fetchPhotosNextPage()
                isLoading = false
                view?.reloadRows(from: oldCount, to: numberOfRows)
            } catch {
                isLoading = false
                view?.showPageRetry { [weak self] in self?.loadNextPage() }
            }
        }
    }

    @MainActor
    func configureCell(_ cell: ImagesListCell, at indexPath: IndexPath) {
        guard imagesListService.photos.indices.contains(indexPath.row) else { return }
        let photo = imagesListService.photos[indexPath.row]
        cell.likeButton.isEnabled = !pendingLikes.contains(photo.id)
        if let name = photo.assetName, let image = UIImage(named: name) {
            cell.configure(image: image, dateText: "", isLiked: photo.isLiked)
            return
        }
        cell.cellImage.kf.indicatorType = .activity
        let placeholder = UIImage(named: "imagesListPlaceholder")
        let isLiked = photo.isLiked
        let text = helper.dateText(for: photo.createdAt)
        if let placeholder { cell.configure(image: placeholder, dateText: text, isLiked: isLiked) }
        let preferredURLString = photo.regularImageURL ?? photo.thumbImageURL
        if let urlString = preferredURLString, let url = URL(string: urlString) {
            cell.cellImage.kf.setImage(with: url, placeholder: placeholder) { _ in }
        }
        cell.likeButton.isSelected = photo.isLiked
    }

    func cellHeight(for tableView: UITableView, at indexPath: IndexPath) -> CGFloat {
        guard imagesListService.photos.indices.contains(indexPath.row) else { return tableView.rowHeight }
        let photo = imagesListService.photos[indexPath.row]
        return helper.cellHeight(for: tableView, photo: photo)
    }

    func didTapLike(at indexPath: IndexPath) {
        guard imagesListService.photos.indices.contains(indexPath.row) else { return }
        let current = imagesListService.photos[indexPath.row]
        guard pendingLikes.insert(current.id).inserted else { return }
        view?.setLikeEnabled(false, at: indexPath)
        Task { [weak self] in
            guard let self else { return }
            if current.assetName == nil { hud.show() }
            defer {
                if current.assetName == nil { hud.dismiss() }
                pendingLikes.remove(current.id)
                view?.setLikeEnabled(true, at: indexPath)
            }
            do {
                let liked = try await imagesListService.changeLike(photoId: current.id, isLike: !current.isLiked)
                recentLikes.update(current, isLiked: liked)
                view?.setLiked(liked, at: indexPath)
            } catch {
                view?.showError(message: error.localizedDescription)
            }
        }
    }

    func imageURLForDetails(at indexPath: IndexPath) -> URL? {
        guard imagesListService.photos.indices.contains(indexPath.row) else { return nil }
        let photo = imagesListService.photos[indexPath.row]
        let preferredURLString = photo.largeImageURL ?? photo.regularImageURL ?? photo.thumbImageURL
        if let urlString = preferredURLString, let url = URL(string: urlString) {
            return url
        }
        return nil
    }
}
