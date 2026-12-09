//
//  APIClient.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol APIClientProtocol {
    func send<E: Endpoint>(_ endpoint: E) async throws -> E.Response
}

final class APIClient: APIClientProtocol {
    private let config: ApiConfig
    private let session: URLSession
    private let tokenProvider: TokenProviderProtocol
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(config: ApiConfig = .production,
         tokenProvider: TokenProviderProtocol = FirebaseTokenProvider(),
         session: URLSession = .shared,
         encoder: JSONEncoder = .magikards,
         decoder: JSONDecoder = .magikards) {
        self.config = config
        self.tokenProvider = tokenProvider
        self.session = session
        self.encoder = encoder
        self.decoder = decoder
    }

    func send<E>(_ endpoint: E) async throws -> E.Response where E : Endpoint {
        try await send(endpoint, isRetry: false)
    }

    private func send<E: Endpoint>(_ endpoint: E, isRetry: Bool) async throws -> E.Response {
        let request = try await makeRequest(for: endpoint, forcingTokenRefresh: isRetry)
        logRequest(request)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            throw APIError.network(urlError)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.unexpectedStatus(-1, body: nil)
        }
        logResponse(http, data: data)

        switch http.statusCode {
        case 200...299:
            return try decodeData(data, as: E.Response.self)
        // Un 401 se decide en el middleware de auth antes de tocar datos,
        // así que reintentar una vez con un token nuevo es seguro.
        case 401 where endpoint.requiresAuth && !isRetry:
            return try await send(endpoint, isRetry: true)
        default:
            throw makeError(status: http.statusCode, data: data)
        }
    }

    private func makeRequest<E: Endpoint>(for endpoint: E,
                                          forcingTokenRefresh: Bool) async throws -> URLRequest {
        let base = config.baseURL.absoluteString.hasSuffix("/")
            ? String(config.baseURL.absoluteString.dropLast())
            : config.baseURL.absoluteString
        let path = endpoint.path.hasPrefix("/") ? endpoint.path : "/" + endpoint.path

        guard var components = URLComponents(string: base + path) else {
            throw APIError.invalidURL
        }
        if let queryItems = endpoint.queryItems, !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        guard let url = components.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.timeoutInterval = config.timeout
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let body = endpoint.body {
            do {
                request.httpBody = try encoder.encode(AnyEncodable(body))
            } catch {
                throw APIError.decoding("No se pudo serializar el cuerpo: \(error.localizedDescription)")
            }
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        if endpoint.requiresAuth {
            let token = try await tokenProvider.currentToken(forcingRefresh: forcingTokenRefresh)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    //La API envuelve todo en { success, data, error }: aquí se saca `data`
    private func decodeData<T: Decodable>(_ data: Data, as type: T.Type) throws -> T {
        if data.isEmpty, let empty = EmptyResponse() as? T {
            return empty
        }
        do {
            let envelope = try decoder.decode(APIEnvelope<T>.self, from: data)
            guard let value = envelope.data else {
                if let empty = EmptyResponse() as? T { return empty }
                throw APIError.decoding("La respuesta no trae 'data'.")
            }
            return value
        } catch let error as APIError {
            throw error
        } catch let decodingError as DecodingError {
            throw APIError.decoding(Self.describe(decodingError))
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }

    private func makeError(status: Int, data: Data) -> APIError {
        if let envelope = try? decoder.decode(APIEnvelope<EmptyResponse>.self, from: data),
           let payload = envelope.error {
            let code = APIErrorCode(code: payload.code)
            let message = payload.message.isEmpty ? code.defaultMessage : payload.message
            return .api(code: code, message: message, status: status)
        }
        let body = String(data: data, encoding: .utf8)
        return .unexpectedStatus(status, body: (body?.isEmpty ?? true) ? nil : body)
    }

    /// Mensajes de decodificación legibles: dicen qué llave falló y dónde.
    private static func describe(_ error: DecodingError) -> String {
        switch error {
        case .keyNotFound(let key, let context):
            return "falta la llave '\(key.stringValue)' en \(location(of: context))"
        case .typeMismatch(let type, let context):
            return "se esperaba \(type) en \(location(of: context))"
        case .valueNotFound(let type, let context):
            return "llegó null donde se esperaba \(type) en \(location(of: context))"
        case .dataCorrupted(let context):
            return "JSON inválido en \(location(of: context)): \(context.debugDescription)"
        @unknown default:
            return error.localizedDescription
        }
    }

    private static func location(of context: DecodingError.Context) -> String {
        let path = context.codingPath.map(\.stringValue).joined(separator: ".")
        return path.isEmpty ? "la raíz del JSON" : "'\(path)'"
    }
}

private extension APIClient {
    /// Imprime el cURL equivalente, con el token oculto.
    func logRequest(_ request: URLRequest) {
        guard config.isLoggingEnabled else { return }
        var parts = ["curl -X \(request.httpMethod ?? "GET") '\(request.url?.absoluteString ?? "")'"]
        for (key, value) in request.allHTTPHeaderFields ?? [:] {
            let safeValue = key.lowercased() == "authorization" ? "Bearer <idToken oculto>" : value
            parts.append("-H '\(key): \(safeValue)'")
        }
        if let body = request.httpBody, let json = String(data: body, encoding: .utf8) {
            parts.append("-d '\(json)'")
        }
        print("➡️ [API] " + parts.joined(separator: " \\\n     "))
    }

    func logResponse(_ response: HTTPURLResponse, data: Data) {
        guard config.isLoggingEnabled else { return }
        let icon = (200...299).contains(response.statusCode) ? "✅" : "⚠️"
        let body = String(data: data, encoding: .utf8) ?? "<\(data.count) bytes>"
        print("\(icon) [API] \(response.statusCode) \(response.url?.path ?? "")\n\(body)")
    }
}
