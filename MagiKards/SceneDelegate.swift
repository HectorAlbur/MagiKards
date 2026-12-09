//
//  SceneDelegate.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 24/09/26.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    private var coordinator: AppCoordinator?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }
        let window = UIWindow(windowScene: windowScene)
        let navigationController = UINavigationController()//aquí ya tiene embebida la vista
        //El coordinator recibe la ventana porque al iniciar sesión cambia la raíz por las pestañas
        let coordinator = AppCoordinator(window: window,
                                         navigationController: navigationController,
                                         factory: AppDIContainer())
        coordinator.start()
        self.window = window
        self.coordinator = coordinator
    }

    func sceneDidDisconnect(_ scene: UIScene) {
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
    }

    func sceneWillResignActive(_ scene: UIScene) {
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
    }
}
