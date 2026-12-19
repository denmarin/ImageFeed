//
//  ImagesListCell.swift
//  ImageFeed
//
//  Created by Yury Semenyushkin on 09.10.25.
//

import UIKit
import Kingfisher

protocol ImagesListCellDelegate: AnyObject {
    func imageListCellDidTapLike(_ cell: ImagesListCell)
}

final class ImagesListCell: UITableViewCell {
    
    @IBOutlet weak var cellImage: UIImageView!
    @IBOutlet weak var likeButton: UIButton!
    @IBOutlet weak var dateLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        likeButton.accessibilityIdentifier = "likeButton"
    }
    
    static let reuseIdentifier = "ImagesListCell"
    weak var delegate: ImagesListCellDelegate?
    
    @IBAction private func likeTapped(_ sender: UIButton) {
        delegate?.imageListCellDidTapLike(self)
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        cellImage.image = nil
        dateLabel.text = nil
        likeButton.isEnabled = true
        likeButton.isSelected = false
		cellImage.kf.cancelDownloadTask()
    }
    
    func setLiked(_ isLiked: Bool) {
        likeButton.isSelected = isLiked
        likeButton.accessibilityLabel = isLiked ? "Убрать отметку «Нравится»" : "Нравится"
    }

    func configure(image: UIImage, dateText: String, isLiked: Bool) {
        cellImage.image = image
        dateLabel.text = dateText
        setLiked(isLiked)
        
        cellImage.layer.cornerRadius = 16
        cellImage.layer.masksToBounds = true
    }
}

