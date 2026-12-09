//
//  HomeCoordinator.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 19/11/26.
//

import Foundation
import UIKit

protocol Coordinator: AnyObject {
    func start()
}

//Pestaña Tienda: catálogo → detalle del producto
final class HomeCoordinator: Coordinator {
    let navigationController = UINavigationController()
    private let factory: ViewControllerFactory

    init(factory: ViewControllerFactory) {
        self.factory = factory
        navigationController.tabBarItem = UITabBarItem(title: "Tienda",
                                                       image: UIImage(systemName: "storefront"),
                                                       selectedImage: UIImage(systemName: "storefront.fill"))
    }

    func start() {
        let home = factory.makeHomeViewController { [weak self] product in
            self?.showDetail(of: product)
        }
        // animated:true sobre un navigation controller que todavía no está en
        // la ventana deja la vista sin instalar (pantalla en blanco).
        navigationController.setViewControllers([home], animated: false)
    }

    private func showDetail(of product: Product) {
        let detail = factory.makeProductDetailViewController(product: product) { [weak self] in
            self?.navigationController.popViewController(animated: true)
        }
        navigationController.pushViewController(detail, animated: true)
    }
}
