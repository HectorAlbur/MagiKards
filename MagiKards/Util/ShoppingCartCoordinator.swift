//
//  ShoppingCartCoordinator.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 19/11/26.
//

import UIKit

//Pestaña Carrito
final class ShoppingCartCoordinator: Coordinator {
    let navigationController = UINavigationController()
    private let factory: ViewControllerFactory
    private let onGoShopping: () -> Void
    private let onOrderCompleted: () -> Void

    init(factory: ViewControllerFactory,
         onGoShopping: @escaping () -> Void,
         onOrderCompleted: @escaping () -> Void) {
        self.factory = factory
        self.onGoShopping = onGoShopping
        self.onOrderCompleted = onOrderCompleted
        navigationController.tabBarItem = UITabBarItem(title: "Carrito",
                                                       image: UIImage(systemName: "cart"),
                                                       selectedImage: UIImage(systemName: "cart.fill"))
    }

    func start() {
        let cart = factory.makeCartViewController(onGoShopping: onGoShopping,
                                                  onOrderCompleted: onOrderCompleted)
        navigationController.setViewControllers([cart], animated: false)
    }
}
