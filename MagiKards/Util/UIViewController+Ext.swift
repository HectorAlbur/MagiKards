//
//  UIViewController+Ext.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 29/10/26.
//

import UIKit

extension UIViewController {
    private var loaderViewTag: Int { 987_654 }

    //Vistas donde podría haber quedado un loader (la pantalla, su navigation y su tab bar)
    private var loaderHostCandidates: [UIView] {
        [viewIfLoaded,
         navigationController?.viewIfLoaded,
         tabBarController?.viewIfLoaded].compactMap { $0 }
    }

    func showLoader() {
        guard loaderHostCandidates.allSatisfy({ $0.viewWithTag(loaderViewTag) == nil }) else { return }

        let loader = LoaderViewController(nibName: "LoaderViewController", bundle: nil)
        let host: UIView = view

        addChild(loader)
        loader.view.tag = loaderViewTag
        loader.view.translatesAutoresizingMaskIntoConstraints = false
        loader.view.alpha = 0
        host.addSubview(loader.view)
        NSLayoutConstraint.activate([
            loader.view.topAnchor.constraint(equalTo: host.topAnchor),
            loader.view.bottomAnchor.constraint(equalTo: host.bottomAnchor),
            loader.view.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            loader.view.trailingAnchor.constraint(equalTo: host.trailingAnchor)
        ])
        loader.didMove(toParent: self)
        UIView.animate(withDuration: 0.2) {
            loader.view.alpha = 1
        }
    }

    func hideLoader() {
        for child in children.compactMap({ $0 as? LoaderViewController }) {
            child.willMove(toParent: nil)
            child.removeFromParent()
        }
        if let navigationController = navigationController {
            for child in navigationController.children.compactMap({ $0 as? LoaderViewController }) {
                child.willMove(toParent: nil)
                child.removeFromParent()
            }
        }
        for host in loaderHostCandidates {
            while let loaderView = host.viewWithTag(loaderViewTag) {
                loaderView.removeFromSuperview()
            }
        }
    }

    //Alerta sencilla para mostrar mensajes al usuario
    func showAlert(title: String, message: String, onDismiss: (() -> Void)? = nil) {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in
                self?.showAlert(title: title, message: message, onDismiss: onDismiss)
            }
            return
        }
        let presenter = topMostViewController()
        guard !(presenter is UIAlertController) else { return }

        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Aceptar", style: .default) { _ in
            onDismiss?()
        })
        presenter.present(alert, animated: true)
    }

    func showErrorAlert(message: String, onDismiss: (() -> Void)? = nil) {
        showAlert(title: "Error", message: message, onDismiss: onDismiss)
    }

    private func topMostViewController() -> UIViewController {
        if let presented = presentedViewController {
            return presented.topMostViewController()
        }
        if let navigation = self as? UINavigationController,
           let visible = navigation.visibleViewController {
            return visible.topMostViewController()
        }
        if let tabBar = self as? UITabBarController,
           let selected = tabBar.selectedViewController {
            return selected.topMostViewController()
        }
        return self
    }
}
