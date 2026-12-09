//
//  UserRepository.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol UserRepositoryProtocol {
    /// Perfil del usuario con sesión, o `nil` si todavía no lo guarda.
    func fetchProfile() async throws -> UserProfile?
    func saveProfile(_ request: UserProfileRequest) async throws -> UserProfile
}

final class UserRepository: UserRepositoryProtocol {
    private let client: APIClientProtocol

    init(client: APIClientProtocol) {
        self.client = client
    }

    func fetchProfile() async throws -> UserProfile? {
        do {
            return try await client.send(GetMyProfile())
        } catch let error as APIError where error.code == .profileNotFound {
            //Que no exista el perfil no es un error para la app: solo falta completarlo
            return nil
        }
    }

    func saveProfile(_ request: UserProfileRequest) async throws -> UserProfile {
        try await client.send(SaveMyProfile(request: request))
    }
}
