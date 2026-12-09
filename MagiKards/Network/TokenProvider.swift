//
//  TokenProvider.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation
import FirebaseAuth

protocol TokenProviderProtocol {
    func currentToken(forcingRefresh: Bool) async throws -> String
}

extension TokenProviderProtocol {
    func currentToken() async throws -> String {
        try await currentToken(forcingRefresh: false)
    }
}

final class FirebaseTokenProvider: TokenProviderProtocol {
    private let auth: Auth

    init(auth: Auth = Auth.auth()) {
        self.auth = auth
    }

    /// El ID token dura 1 hora. Con `forcingRefresh: false` Firebase devuelve
    /// el token en caché y lo renueva solo cuando está por expirar.
    func currentToken(forcingRefresh: Bool) async throws -> String {
        guard let user = auth.currentUser else {
            throw APIError.missingToken
        }
        do {
            let result = try await user.getIDTokenResult(forcingRefresh: forcingRefresh)
            return result.token
        } catch let urlError as URLError {
            throw APIError.network(urlError)
        } catch {
            throw APIError.missingToken
        }
    }
}
