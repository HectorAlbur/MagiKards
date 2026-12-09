//
//  CartViewController.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import UIKit

//Pestaña Carrito
final class CartViewController: UIViewController {

    @IBOutlet weak var itemsCountLabel: UILabel!
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var summaryView: UIView!
    @IBOutlet weak var subtotalLabel: UILabel!
    @IBOutlet weak var shippingLabel: UILabel!
    @IBOutlet weak var totalLabel: UILabel!
    @IBOutlet weak var checkoutButton: UIButton!
    @IBOutlet weak var emptyStateView: UIStackView!

    private let presenter: CartPresenter
    private var items: [CartLineItem] = []

    init(presenter: CartPresenter) {
        self.presenter = presenter
        super.init(nibName: "CartViewController", bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(CartItemCell.nib, forCellReuseIdentifier: CartItemCell.reuseIdentifier)
        emptyStateView.isHidden = true
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        presenter.viewWillAppear()
    }

    @IBAction func checkout(_ sender: UIButton) {
        presenter.didTapCheckout()
    }

    @IBAction func goShopping(_ sender: UIButton) {
        presenter.didTapGoShopping()
    }
}

extension CartViewController: CartView {
    func manageLoader(_ isLoading: Bool) {
        isLoading ? showLoader() : hideLoader()
    }

    func showErrorMessage(_ message: String) {
        showErrorAlert(message: message)
    }

    func showCart(_ items: [CartLineItem], summary: CartSummary) {
        self.items = items
        tableView.reloadData()
        tableView.isHidden = false
        summaryView.isHidden = false
        emptyStateView.isHidden = true
        itemsCountLabel.text = summary.pieces
        subtotalLabel.text = summary.subtotal
        shippingLabel.text = summary.shipping
        totalLabel.text = summary.total
        checkoutButton.isEnabled = summary.canCheckout
        checkoutButton.alpha = summary.canCheckout ? 1 : 0.5
    }

    func showEmptyCart() {
        items = []
        tableView.reloadData()
        tableView.isHidden = true
        summaryView.isHidden = true
        emptyStateView.isHidden = false
        itemsCountLabel.text = "0 piezas"
    }

    func confirmCheckout(total: String, pieces: Int) {
        let alert = UIAlertController(title: "Confirmar compra",
                                      message: "Vas a pagar \(total) por \(pieces) pieza(s), envío incluido.\nEl pago es simulado.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Pagar", style: .default) { [weak self] _ in
            self?.presenter.checkoutConfirmed()
        })
        present(alert, animated: true)
    }

    func showOrderCompleted(title: String, message: String) {
        showAlert(title: title, message: message)
    }
}

extension CartViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CartItemCell.reuseIdentifier,
                                                       for: indexPath) as? CartItemCell else {
            return UITableViewCell()
        }
        let item = items[indexPath.row]
        cell.configure(with: item)
        cell.onQuantityChange = { [weak self] quantity in
            self?.presenter.didChangeQuantity(productId: item.productId, quantity: quantity)
        }
        return cell
    }
}

extension CartViewController: UITableViewDelegate {
    //Deslizar a la izquierda para quitar un producto
    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let delete = UIContextualAction(style: .destructive, title: "Quitar") { [weak self] _, _, completion in
            self?.presenter.didRequestDelete(at: indexPath.row)
            completion(true)
        }
        delete.image = UIImage(systemName: "trash")
        return UISwipeActionsConfiguration(actions: [delete])
    }
}
