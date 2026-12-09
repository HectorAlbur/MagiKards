//
//  ProductDetailViewController.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import UIKit

final class ProductDetailViewController: UIViewController {

    @IBOutlet weak var productImageView: UIImageView!
    @IBOutlet weak var typeLabel: UILabel!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var expansionLabel: UILabel!
    @IBOutlet weak var priceLabel: UILabel!
    @IBOutlet weak var conditionLabel: UILabel!
    @IBOutlet weak var languageLabel: UILabel!
    @IBOutlet weak var numberLabel: UILabel!
    @IBOutlet weak var rarityLabel: UILabel!
    @IBOutlet weak var stockLabel: UILabel!
    @IBOutlet weak var quantityLabel: UILabel!
    @IBOutlet weak var quantityStepper: UIStepper!
    @IBOutlet weak var addToCartButton: UIButton!

    private let presenter: ProductDetailPresenter
    private var imageTask: Task<Void, Never>?

    init(presenter: ProductDetailPresenter) {
        self.presenter = presenter
        super.init(nibName: "ProductDetailViewController", bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
        presenter.viewDidLoad()
    }

    @IBAction func quantityChanged(_ sender: UIStepper) {
        presenter.didChangeQuantity(Int(sender.value))
    }

    @IBAction func addToCart(_ sender: UIButton) {
        presenter.didTapAddToCart()
    }
}

extension ProductDetailViewController: ProductDetailView {
    func manageLoader(_ isLoading: Bool) {
        isLoading ? showLoader() : hideLoader()
    }

    func showErrorMessage(_ message: String) {
        showErrorAlert(message: message)
    }

    func showProduct(_ detail: ProductDetailItem) {
        title = detail.name
        typeLabel.text = detail.type
        nameLabel.text = detail.name
        expansionLabel.text = detail.expansion
        priceLabel.text = detail.price
        conditionLabel.text = detail.condition
        languageLabel.text = detail.language
        numberLabel.text = detail.number
        rarityLabel.text = detail.rarity
        stockLabel.text = detail.stock
        stockLabel.textColor = UIColor(named: detail.isAvailable ? "marketText" : "marketGold")
        addToCartButton.isEnabled = detail.isAvailable
        addToCartButton.alpha = detail.isAvailable ? 1 : 0.5
        addToCartButton.setTitle(detail.isAvailable ? "Agregar al carrito" : "Agotado", for: .normal)
        quantityStepper.isEnabled = detail.isAvailable
        imageTask?.cancel()
        imageTask = productImageView.setImage(from: detail.imageURL, placeholder: detail.placeholderSymbol)
    }

    func showQuantity(_ quantity: Int, maximum: Int) {
        quantityStepper.maximumValue = Double(maximum)
        quantityStepper.value = Double(quantity)
        quantityLabel.text = "\(quantity)"
    }

    func showAddedToCart(message: String) {
        showAlert(title: "¡Listo!", message: message) { [weak self] in
            self?.presenter.didConfirmAdded()
        }
    }
}
