//
//  ProfileCoordinator.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 19/11/26.
//

import UIKit

//Pestaña Perfil: perfil → editar perfil / mis pedidos
final class ProfileCoordinator: Coordinator {
    let navigationController = UINavigationController()
    private let factory: ViewControllerFactory
    private let onLogout: () -> Void

    init(factory: ViewControllerFactory, onLogout: @escaping () -> Void) {
        self.factory = factory
        self.onLogout = onLogout
        navigationController.tabBarItem = UITabBarItem(title: "Perfil",
                                                       image: UIImage(systemName: "person"),
                                                       selectedImage: UIImage(systemName: "person.fill"))
    }

    func start() {
        let profile = factory.makeProfileViewController(
            onEditProfile: { [weak self] in
                self?.showEditProfile()
            },
            onShowOrders: { [weak self] in
                self?.showOrders()
            },
            onLogout: onLogout)
        navigationController.setViewControllers([profile], animated: false)
    }

    private func showEditProfile() {
        let edit = factory.makePersonalInfoViewController(isOnboarding: false) { [weak self] in
            self?.navigationController.popViewController(animated: true)
        }
        navigationController.pushViewController(edit, animated: true)
    }

    private func showOrders() {
        navigationController.pushViewController(factory.makeOrdersViewController(), animated: true)
    }
}
