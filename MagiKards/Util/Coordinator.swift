//
//  Coordinator.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 08/10/26.
//
import UIKit

//Intancia vistas y las muestra mediante el viewController
final class AppCoordinator {
    private let window: UIWindow
    private let navigationController: UINavigationController
    private let factory: ViewControllerFactory
    private var mainTabCoordinator: MainTabCoordinator?

    init(window: UIWindow,
         navigationController: UINavigationController,
         factory: ViewControllerFactory) {
        self.window = window
        self.navigationController = navigationController
        self.factory = factory
    }

    //La primera pantalla de la app es Welcome
    func start() {
        showWelcome()
        window.rootViewController = navigationController
        window.makeKeyAndVisible()
    }

    private func showWelcome() {
        let viewController = factory.makeWelcomeViewController(
            onShowLogin: { [weak self] in
                self?.showLogin()
            },
            onShowSignUp: { [weak self] in
                self?.showSignUp()
            })
        navigationController.setViewControllers([viewController], animated: false)
    }

    private func showLogin() {
        //Si ya venimos de Login (Login → Registro → "Ya tengo una cuenta") regresamos en lugar de apilar otra pantalla
        if let login = navigationController.viewControllers.first(where: { $0 is LoginViewController }) {
            navigationController.popToViewController(login, animated: true)
            return
        }
        let viewController = factory.makeLoginViewController(
            onLoginSuccess: { [weak self] _ in
                self?.showMainTabs()
            },
            onShowSignUp: { [weak self] in
                self?.showSignUp()
            })
        navigationController.pushViewController(viewController, animated: true)
    }

    private func showSignUp() {
        //Mismo caso que en showLogin, pero al revés
        if let signUp = navigationController.viewControllers.first(where: { $0 is SignUpViewController }) {
            navigationController.popToViewController(signUp, animated: true)
            return
        }
        let viewController = factory.makeSignUpViewController(
            onSignUpSuccess: { [weak self] _ in
                self?.showPersonalInfo()
            },
            onShowLogin: { [weak self] in
                self?.showLogin()
            })
        navigationController.pushViewController(viewController, animated: true)
    }

    //Después de registrarse el usuario completa su perfil de entrenador (como en Bankodemia)
    private func showPersonalInfo() {
        let viewController = factory.makePersonalInfoViewController(isOnboarding: true) { [weak self] in
            self?.showMainTabs()
        }
        //Ya tiene cuenta: no tiene sentido regresar al registro
        viewController.navigationItem.hidesBackButton = true
        navigationController.pushViewController(viewController, animated: true)
    }

    //Al iniciar sesión se cambia la raíz de la ventana por las pestañas Tienda / Carrito / Perfil
    private func showMainTabs() {
        let coordinator = MainTabCoordinator(factory: factory) { [weak self] in
            self?.logout()
        }
        coordinator.start()
        mainTabCoordinator = coordinator
        setRoot(coordinator.tabBarController)
    }

    private func logout() {
        mainTabCoordinator = nil
        showWelcome()
        setRoot(navigationController)
    }

    private func setRoot(_ viewController: UIViewController) {
        window.rootViewController = viewController
        UIView.transition(with: window,
                          duration: 0.3,
                          options: .transitionCrossDissolve,
                          animations: nil)
    }
}

protocol ViewControllerFactory {
    //Acceso y registro
    func makeWelcomeViewController(onShowLogin: @escaping () -> Void,
                                   onShowSignUp: @escaping () -> Void) -> UIViewController
    func makeLoginViewController(onLoginSuccess: @escaping (User) -> Void,
                                 onShowSignUp: @escaping () -> Void) -> UIViewController
    func makeSignUpViewController(onSignUpSuccess: @escaping (User) -> Void,
                                  onShowLogin: @escaping () -> Void) -> UIViewController
    func makePersonalInfoViewController(isOnboarding: Bool,
                                        onSaved: @escaping () -> Void) -> UIViewController
    //Pestaña Tienda
    func makeHomeViewController(onSelectProduct: @escaping (Product) -> Void) -> UIViewController
    func makeProductDetailViewController(product: Product,
                                         onAddedToCart: @escaping () -> Void) -> UIViewController
    //Pestaña Carrito
    func makeCartViewController(onGoShopping: @escaping () -> Void,
                                onOrderCompleted: @escaping () -> Void) -> UIViewController
    //Pestaña Perfil
    func makeProfileViewController(onEditProfile: @escaping () -> Void,
                                   onShowOrders: @escaping () -> Void,
                                   onLogout: @escaping () -> Void) -> UIViewController
    func makeOrdersViewController() -> UIViewController

    //Cada que hagamos una pantalla se agrega aquí su método.
    //Si alguna pantalla necesitara una dependencia, la dependencia se pone como
    //parámetro del método respectivo
}

final class AppDIContainer: ViewControllerFactory {
    private let apiClient: APIClientProtocol
    private let authRepository: AuthRepositoryProtocol
    private let userRepository: UserRepositoryProtocol
    private let productRepository: ProductRepositoryProtocol
    private let cartRepository: CartRepositoryProtocol
    private let orderRepository: OrderRepositoryProtocol

    //Un solo cliente y un solo repositorio de cada tipo, compartidos por todas las pantallas
    init(apiClient: APIClientProtocol = APIClient(),
         authRepository: AuthRepositoryProtocol = FirebaseAuthRepository()) {
        self.apiClient = apiClient
        self.authRepository = authRepository
        self.userRepository = UserRepository(client: apiClient)
        self.productRepository = ProductRepository(client: apiClient)
        self.cartRepository = CartRepository(client: apiClient)
        self.orderRepository = OrderRepository(client: apiClient)
    }

    func makeWelcomeViewController(onShowLogin: @escaping () -> Void,
                                   onShowSignUp: @escaping () -> Void) -> UIViewController {
        let presenter = WelcomePresenter(onShowLogin: onShowLogin,
                                         onShowSignUp: onShowSignUp)
        return WelcomeViewController(presenter: presenter)
    }

    func makeLoginViewController(onLoginSuccess: @escaping (User) -> Void,
                                 onShowSignUp: @escaping () -> Void) -> UIViewController {
        let presenter = LoginPresenter(onLoginSuccess: onLoginSuccess,
                                       onShowSignUp: onShowSignUp,
                                       validator: LoginValidator(),
                                       authRepository: authRepository)
        let viewController = LoginViewController(presenter: presenter)
        presenter.view = viewController
        return viewController
    }

    func makeSignUpViewController(onSignUpSuccess: @escaping (User) -> Void,
                                  onShowLogin: @escaping () -> Void) -> UIViewController {
        let presenter = SignUpPresenter(onSignUpSuccess: onSignUpSuccess,
                                        onShowLogin: onShowLogin,
                                        validator: SignUpValidator(),
                                        authRepository: authRepository)
        let viewController = SignUpViewController(presenter: presenter)
        presenter.view = viewController
        return viewController
    }

    func makePersonalInfoViewController(isOnboarding: Bool,
                                        onSaved: @escaping () -> Void) -> UIViewController {
        let presenter = PersonalInfoPresenter(isOnboarding: isOnboarding,
                                              authRepository: authRepository,
                                              userRepository: userRepository,
                                              onSaved: onSaved)
        let viewController = PersonalInfoViewController(presenter: presenter)
        presenter.view = viewController
        return viewController
    }

    func makeHomeViewController(onSelectProduct: @escaping (Product) -> Void) -> UIViewController {
        let presenter = HomePresenter(authRepository: authRepository,
                                      productRepository: productRepository,
                                      cartRepository: cartRepository,
                                      onSelectProduct: onSelectProduct)
        let viewController = HomeViewController(presenter: presenter)
        presenter.view = viewController
        return viewController
    }

    func makeProductDetailViewController(product: Product,
                                         onAddedToCart: @escaping () -> Void) -> UIViewController {
        let presenter = ProductDetailPresenter(product: product,
                                               productRepository: productRepository,
                                               cartRepository: cartRepository,
                                               onAddedToCart: onAddedToCart)
        let viewController = ProductDetailViewController(presenter: presenter)
        presenter.view = viewController
        return viewController
    }

    func makeCartViewController(onGoShopping: @escaping () -> Void,
                                onOrderCompleted: @escaping () -> Void) -> UIViewController {
        let presenter = CartPresenter(cartRepository: cartRepository,
                                      productRepository: productRepository,
                                      orderRepository: orderRepository,
                                      onGoShopping: onGoShopping,
                                      onOrderCompleted: onOrderCompleted)
        let viewController = CartViewController(presenter: presenter)
        presenter.view = viewController
        return viewController
    }

    func makeProfileViewController(onEditProfile: @escaping () -> Void,
                                   onShowOrders: @escaping () -> Void,
                                   onLogout: @escaping () -> Void) -> UIViewController {
        let presenter = ProfilePresenter(authRepository: authRepository,
                                         userRepository: userRepository,
                                         orderRepository: orderRepository,
                                         onEditProfile: onEditProfile,
                                         onShowOrders: onShowOrders,
                                         onLogout: onLogout)
        let viewController = ProfileViewController(presenter: presenter)
        presenter.view = viewController
        return viewController
    }

    func makeOrdersViewController() -> UIViewController {
        let presenter = OrdersPresenter(orderRepository: orderRepository)
        let viewController = OrdersViewController(presenter: presenter)
        presenter.view = viewController
        return viewController
    }
}
