//
//  PersonalInfoPresenter.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 13/10/26.
//

import Foundation

protocol PersonalInfoView: AnyObject {
    func manageLoader(_ isLoading: Bool)
    func showErrorMessage(_ message: String)
    func showTexts(title: String, subtitle: String, button: String)
    func showProfile(name: String, lastName: String, trainerName: String, email: String)
    func showSaved(message: String)
}

//Se usa en dos lugares: justo después del registro (isOnboarding) y desde Perfil → Editar perfil
final class PersonalInfoPresenter {
    weak var view: PersonalInfoView?

    private let isOnboarding: Bool
    private let authRepository: AuthRepositoryProtocol
    private let userRepository: UserRepositoryProtocol
    private let onSaved: () -> Void
    private let minNameLength = 2

    init(isOnboarding: Bool,
         authRepository: AuthRepositoryProtocol,
         userRepository: UserRepositoryProtocol,
         onSaved: @escaping () -> Void) {
        self.isOnboarding = isOnboarding
        self.authRepository = authRepository
        self.userRepository = userRepository
        self.onSaved = onSaved
    }

    func viewDidLoad() {
        if isOnboarding {
            view?.showTexts(title: "Tu identidad\nde entrenador.",
                            subtitle: "Completa tu perfil para empezar tu colección.",
                            button: "Guardar y entrar a la tienda")
        } else {
            view?.showTexts(title: "Edita tu\nperfil.",
                            subtitle: "Así te verán en MagiKards.",
                            button: "Guardar cambios")
        }
        let user = authRepository.currentUser
        view?.showProfile(name: user?.name ?? "", lastName: "", trainerName: "", email: user?.email ?? "")
        loadProfile()
    }

    func didTapSave(name: String, lastName: String, trainerName: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let lastName = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trainerName = trainerName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "@", with: "")
        guard name.count >= minNameLength else {
            view?.showErrorMessage("El nombre debe tener al menos \(minNameLength) caracteres.")
            return
        }
        guard !trainerName.contains(" ") else {
            view?.showErrorMessage("El nombre de entrenador no puede tener espacios.")
            return
        }
        let request = UserProfileRequest(nombre: name,
                                         apellidos: lastName.isEmpty ? nil : lastName,
                                         nombreEntrenador: trainerName.isEmpty ? nil : trainerName)
        view?.manageLoader(true)
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                _ = try await self.userRepository.saveProfile(request)
                self.view?.manageLoader(false)
                self.view?.showSaved(message: self.isOnboarding
                                     ? "¡Bienvenido a MagiKards, \(name)!"
                                     : "Tu perfil se actualizó.")
            } catch {
                self.view?.manageLoader(false)
                self.view?.showErrorMessage(error.localizedDescription)
            }
        }
    }

    //Se llama al cerrar la alerta de guardado
    func didConfirmSaved() {
        onSaved()
    }

    //Si ya existe un perfil guardado, se rellenan los campos con él
    private func loadProfile() {
        Task { @MainActor [weak self] in
            guard let self = self,
                  let profile = try? await self.userRepository.fetchProfile() else { return }
            self.view?.showProfile(name: profile.nombre,
                                   lastName: profile.apellidos ?? "",
                                   trainerName: profile.nombreEntrenador ?? "",
                                   email: profile.email)
        }
    }
}
