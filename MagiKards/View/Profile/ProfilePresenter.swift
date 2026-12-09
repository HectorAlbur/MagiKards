//
//  ProfilePresenter.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol ProfileView: AnyObject {
    func manageLoader(_ isLoading: Bool)
    func showErrorMessage(_ message: String)
    func showProfile(name: String, trainer: String, email: String)
    func showStats(orders: String, totalSpent: String)
    func confirmLogout()
}

final class ProfilePresenter {
    weak var view: ProfileView?

    private let authRepository: AuthRepositoryProtocol
    private let userRepository: UserRepositoryProtocol
    private let orderRepository: OrderRepositoryProtocol
    private let onEditProfile: () -> Void
    private let onShowOrders: () -> Void
    private let onLogout: () -> Void

    init(authRepository: AuthRepositoryProtocol,
         userRepository: UserRepositoryProtocol,
         orderRepository: OrderRepositoryProtocol,
         onEditProfile: @escaping () -> Void,
         onShowOrders: @escaping () -> Void,
         onLogout: @escaping () -> Void) {
        self.authRepository = authRepository
        self.userRepository = userRepository
        self.orderRepository = orderRepository
        self.onEditProfile = onEditProfile
        self.onShowOrders = onShowOrders
        self.onLogout = onLogout
    }

    //Se recarga al aparecer para reflejar cambios del perfil y pedidos nuevos
    func viewWillAppear() {
        let user = authRepository.currentUser
        view?.showProfile(name: user?.name ?? "Entrenador", trainer: "", email: user?.email ?? "")
        view?.manageLoader(true)
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                async let profileRequest = self.userRepository.fetchProfile()
                async let ordersRequest = self.orderRepository.fetchMyOrders()
                let (profile, orders) = try await (profileRequest, ordersRequest)

                if let profile {
                    let trainer = profile.nombreEntrenador.map { "@\($0)" } ?? "Sin nombre de entrenador"
                    self.view?.showProfile(name: profile.fullName, trainer: trainer, email: profile.email)
                } else {
                    self.view?.showProfile(name: user?.name ?? "Entrenador",
                                           trainer: "Completa tu perfil en \"Editar perfil\"",
                                           email: user?.email ?? "")
                }
                let spent = orders.filter { $0.estado != "cancelado" }.reduce(0) { $0 + $1.totalCentavos }
                self.view?.showStats(orders: "\(orders.count)", totalSpent: Money.formatted(cents: spent))
                self.view?.manageLoader(false)
            } catch {
                self.view?.manageLoader(false)
                self.view?.showErrorMessage(error.localizedDescription)
            }
        }
    }

    func didTapEditProfile() {
        onEditProfile()
    }

    func didTapOrders() {
        onShowOrders()
    }

    func didTapLogout() {
        view?.confirmLogout()
    }

    func logoutConfirmed() {
        do {
            try authRepository.signOut()
            onLogout()
        } catch {
            view?.showErrorMessage(error.localizedDescription)
        }
    }
}
