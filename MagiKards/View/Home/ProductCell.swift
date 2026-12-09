//
//  ProductCell.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import UIKit

final class ProductCell: UITableViewCell {
    static let reuseIdentifier = "ProductCell"

    static var nib: UINib {
        UINib(nibName: "ProductCell", bundle: nil)
    }

    @IBOutlet private weak var productImageView: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var detailLabel: UILabel!
    @IBOutlet private weak var priceLabel: UILabel!
    @IBOutlet private weak var stockLabel: UILabel!
    @IBOutlet private weak var addButton: UIButton!

    var onAdd: (() -> Void)?
    private var imageTask: Task<Void, Never>?

    override func awakeFromNib() {
        super.awakeFromNib()
        backgroundColor = .clear
        addButton.setImage(UIImage(systemName: "plus.circle.fill",
                                   withConfiguration: UIImage.SymbolConfiguration(pointSize: 30)),
                           for: .normal)
        addButton.tintColor = UIColor(named: "marketAccent")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageTask?.cancel()
        onAdd = nil
    }

    func configure(with item: HomeProductItem) {
        nameLabel.text = item.title
        detailLabel.text = item.detail
        priceLabel.text = item.price
        stockLabel.text = item.stock
        stockLabel.textColor = UIColor(named: item.isLowStock ? "marketGold" : "marketMuted")
        addButton.isEnabled = item.isAvailable
        addButton.alpha = item.isAvailable ? 1 : 0.3
        imageTask = productImageView.setImage(from: item.imageURL, placeholder: item.placeholderSymbol)
    }

    @IBAction func addTapped(_ sender: UIButton) {
        onAdd?()
    }
}
