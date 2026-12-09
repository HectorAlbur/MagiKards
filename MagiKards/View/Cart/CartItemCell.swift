//
//  CartItemCell.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import UIKit

final class CartItemCell: UITableViewCell {
    static let reuseIdentifier = "CartItemCell"

    static var nib: UINib {
        UINib(nibName: "CartItemCell", bundle: nil)
    }

    @IBOutlet private weak var productImageView: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var unitPriceLabel: UILabel!
    @IBOutlet private weak var lineTotalLabel: UILabel!
    @IBOutlet private weak var quantityLabel: UILabel!
    @IBOutlet private weak var quantityStepper: UIStepper!

    //Recibe la nueva cantidad cuando el usuario toca + o −
    var onQuantityChange: ((Int) -> Void)?
    private var imageTask: Task<Void, Never>?

    override func awakeFromNib() {
        super.awakeFromNib()
        backgroundColor = .clear
        //Con mínimo 0, bajar de 1 quita el producto del carrito
        quantityStepper.minimumValue = 0
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageTask?.cancel()
        onQuantityChange = nil
    }

    func configure(with item: CartLineItem) {
        nameLabel.text = item.name
        unitPriceLabel.text = item.unitPrice
        unitPriceLabel.textColor = UIColor(named: item.isAvailable ? "marketMuted" : "marketGold")
        lineTotalLabel.text = item.lineTotal
        quantityLabel.text = "×\(item.quantity)"
        quantityStepper.maximumValue = Double(item.maxQuantity)
        quantityStepper.value = Double(item.quantity)
        imageTask = productImageView.setImage(from: item.imageURL, placeholder: item.placeholderSymbol)
    }

    @IBAction func quantityChanged(_ sender: UIStepper) {
        let quantity = Int(sender.value)
        quantityLabel.text = "×\(quantity)"
        onQuantityChange?(quantity)
    }
}
