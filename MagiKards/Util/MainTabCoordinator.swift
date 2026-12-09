//
//  MainTabCoordinator.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 19/11/26.
//

import UIKit

//Arma el UITabBarController con las pestañas Tienda, Carrito y Perfil.
//Cada pestaña tiene su propio coordinator y su propio UINavigationController.
final class MainTabCoordinator: Coordinator {
    let tabBarController = UITabBarController()
    private let factory: ViewControllerFactory
    private let onLogout: () -> Void
    private var children: [Coordinator] = []
    private var cartObserver: NSObjectProtocol?

    private enum Tab: Int {
        case shop, cart, profile
    }

    init(factory: ViewControllerFactory,
         onLogout: @escaping () -> Void) {
        self.factory = factory
        self.onLogout = onLogout
    }

    deinit {
        if let cartObserver {
            NotificationCenter.default.removeObserver(cartObserver)
        }
    }

    func start() {
        let home = HomeCoordinator(factory: factory)
        let cart = ShoppingCartCoordinator(
            factory: factory,
            onGoShopping: { [weak self] in
                self?.select(.shop)
            },
            onOrderCompleted: { [weak self] in
                self?.updateCartBadge(count: 0)
            })
        let profile = ProfileCoordinator(factory: factory, onLogout: onLogout)
        children = [home, cart, profile]
        children.forEach { $0.start() }

        tabBarController.viewControllers = [
            home.navigationController,
            cart.navigationController,
            profile.navigationController
        ]
        configureAppearance()
        observeCart()
    }

    private func select(_ tab: Tab) {
        tabBarController.selectedIndex = tab.rawValue
    }

    //El número de piezas del carrito se muestra como badge en la pestaña Carrito
    private func observeCart() {
        cartObserver = NotificationCenter.default.addObserver(forName: .cartDidChange,
                                                              object: nil,
                                                              queue: .main) { [weak self] notification in
            //queue: .main garantiza que este bloque corre en el hilo principal
            let userInfo = notification.userInfo
            MainActor.assumeIsolated {
                let count = userInfo?[CartNotificationKey.totalPieces] as? Int ?? 0
                self?.updateCartBadge(count: count)
            }
        }
    }

    private func updateCartBadge(count: Int) {
        let item = tabBarController.viewControllers?[Tab.cart.rawValue].tabBarItem
        item?.badgeValue = count > 0 ? "\(count)" : nil
    }

    private func configureAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        tabBarController.tabBar.standardAppearance = appearance
        tabBarController.tabBar.scrollEdgeAppearance = appearance
        tabBarController.tabBar.tintColor = UIColor(named: "marketAccent")
    }
}
