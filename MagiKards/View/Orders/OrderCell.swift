//
//  OrderCell.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import UIKit

final class OrderCell: UITableViewCell {
    static let reuseIdentifier = "OrderCell"

    static var nib: UINib {
        UINib(nibName: "OrderCell", bundle: nil)
    }

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var detailLabel: UILabel!
    @IBOutlet private weak var totalLabel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        backgroundColor = .clear
    }

    func configure(with item: OrderItemViewData) {
        titleLabel.text = item.title
        dateLabel.text = item.date
        detailLabel.text = item.detail
        totalLabel.text = item.total
    }
}
