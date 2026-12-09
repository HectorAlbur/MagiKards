//
//  HomeViewController.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 19/11/26.
//

import UIKit

//Pestaña Tienda: catálogo de productos
final class HomeViewController: UIViewController {

    @IBOutlet weak var greetingLabel: UILabel!
    @IBOutlet weak var filterControl: UISegmentedControl!
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var emptyStateLabel: UILabel!

    private let presenter: HomePresenter
    private var items: [HomeProductItem] = []
    private let refreshControl = UIRefreshControl()

    init(presenter: HomePresenter) {
        self.presenter = presenter
        super.init(nibName: "HomeViewController", bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(ProductCell.nib, forCellReuseIdentifier: ProductCell.reuseIdentifier)
        refreshControl.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl
        presenter.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        presenter.viewWillAppear()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        //El detalle del producto sí usa la barra para el botón de regresar
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    @objc private func pullToRefresh() {
        presenter.didPullToRefresh()
    }

    @IBAction func filterChanged(_ sender: UISegmentedControl) {
        presenter.didChangeFilter(sender.selectedSegmentIndex)
    }
}

extension HomeViewController: HomeView {
    func manageLoader(_ isLoading: Bool) {
        isLoading ? showLoader() : hideLoader()
    }

    func endRefreshing() {
        refreshControl.endRefreshing()
    }

    func showErrorMessage(_ message: String) {
        showErrorAlert(message: message)
    }

    func showGreeting(_ text: String) {
        greetingLabel.text = text
    }

    func showProducts(_ items: [HomeProductItem], emptyMessage: String) {
        self.items = items
        tableView.reloadData()
        emptyStateLabel.text = emptyMessage
        emptyStateLabel.isHidden = !items.isEmpty
    }

    //Aviso pequeño que aparece abajo y se oculta solo (no interrumpe como una alerta)
    func showAddedToCart(_ message: String) {
        let toast = PaddingLabel()
        toast.text = message
        toast.numberOfLines = 2
        toast.textAlignment = .center
        toast.font = UIFont(name: "AvenirNext-DemiBold", size: 14)
        toast.textColor = .white
        toast.backgroundColor = UIColor(named: "marketText")
        toast.layer.cornerRadius = 14
        toast.clipsToBounds = true
        toast.alpha = 0
        toast.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toast)
        NSLayoutConstraint.activate([
            toast.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            toast.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            toast.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])
        UIView.animate(withDuration: 0.25, animations: {
            toast.alpha = 1
        }, completion: { _ in
            UIView.animate(withDuration: 0.25, delay: 1.8, options: [], animations: {
                toast.alpha = 0
            }, completion: { _ in
                toast.removeFromSuperview()
            })
        })
    }
}

extension HomeViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: ProductCell.reuseIdentifier,
                                                       for: indexPath) as? ProductCell else {
            return UITableViewCell()
        }
        cell.configure(with: items[indexPath.row])
        cell.onAdd = { [weak self, weak tableView, weak cell] in
            //Se busca la fila al momento de tocar porque la celda pudo reutilizarse
            guard let cell, let row = tableView?.indexPath(for: cell)?.row else { return }
            self?.presenter.didTapAdd(at: row)
        }
        return cell
    }
}

extension HomeViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        presenter.didSelectItem(at: indexPath.row)
    }
}

//UILabel con margen interno, para el aviso de "agregado al carrito"
final class PaddingLabel: UILabel {
    var insets = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right,
                      height: size.height + insets.top + insets.bottom)
    }
}
