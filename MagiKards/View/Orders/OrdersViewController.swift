//
//  OrdersViewController.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import UIKit

final class OrdersViewController: UIViewController {

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var emptyStateLabel: UILabel!

    private let presenter: OrdersPresenter
    private var items: [OrderItemViewData] = []

    init(presenter: OrdersPresenter) {
        self.presenter = presenter
        super.init(nibName: "OrdersViewController", bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(OrderCell.nib, forCellReuseIdentifier: OrderCell.reuseIdentifier)
        presenter.viewDidLoad()
    }
}

extension OrdersViewController: OrdersView {
    func manageLoader(_ isLoading: Bool) {
        isLoading ? showLoader() : hideLoader()
    }

    func showErrorMessage(_ message: String) {
        showErrorAlert(message: message)
    }

    func showOrders(_ items: [OrderItemViewData]) {
        self.items = items
        tableView.reloadData()
        emptyStateLabel.isHidden = !items.isEmpty
    }

    func showOrderDetail(title: String, message: String) {
        showAlert(title: title, message: message)
    }
}

extension OrdersViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: OrderCell.reuseIdentifier,
                                                       for: indexPath) as? OrderCell else {
            return UITableViewCell()
        }
        cell.configure(with: items[indexPath.row])
        return cell
    }
}

extension OrdersViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        presenter.didSelectItem(at: indexPath.row)
    }
}
