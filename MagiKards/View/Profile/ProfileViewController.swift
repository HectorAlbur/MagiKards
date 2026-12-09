//
//  ProfileViewController.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import UIKit

//Pestaña Perfil
final class ProfileViewController: UIViewController {

    @IBOutlet weak var avatarImageView: UIImageView!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var trainerLabel: UILabel!
    @IBOutlet weak var emailLabel: UILabel!
    @IBOutlet weak var ordersCountLabel: UILabel!
    @IBOutlet weak var totalSpentLabel: UILabel!

    private let presenter: ProfilePresenter

    init(presenter: ProfilePresenter) {
        self.presenter = presenter
        super.init(nibName: "ProfileViewController", bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        avatarImageView.image = UIImage(systemName: "person.crop.circle.fill")
        avatarImageView.contentMode = .scaleAspectFill
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        presenter.viewWillAppear()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        //Editar perfil y Mis pedidos sí usan la barra para regresar
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    @IBAction func editProfile(_ sender: UIButton) {
        presenter.didTapEditProfile()
    }

    @IBAction func showOrders(_ sender: UIButton) {
        presenter.didTapOrders()
    }

    @IBAction func logout(_ sender: UIButton) {
        presenter.didTapLogout()
    }
}

extension ProfileViewController: ProfileView {
    func manageLoader(_ isLoading: Bool) {
        isLoading ? showLoader() : hideLoader()
    }

    func showErrorMessage(_ message: String) {
        showErrorAlert(message: message)
    }

    func showProfile(name: String, trainer: String, email: String) {
        nameLabel.text = name
        trainerLabel.text = trainer
        trainerLabel.isHidden = trainer.isEmpty
        emailLabel.text = email
    }

    func showStats(orders: String, totalSpent: String) {
        ordersCountLabel.text = orders
        totalSpentLabel.text = totalSpent
    }

    func confirmLogout() {
        let alert = UIAlertController(title: "Cerrar sesión",
                                      message: "¿Seguro que quieres salir de MagiKards?",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Cerrar sesión", style: .destructive) { [weak self] _ in
            self?.presenter.logoutConfirmed()
        })
        present(alert, animated: true)
    }
}
