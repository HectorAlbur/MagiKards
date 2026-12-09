//
//  APIError.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//Códigos de error que regresa la API de MagiKards en error.code
enum APIErrorCode: Equatable {
    case unauthenticated
    case forbidden
    case validation
    case notFound
    case profileNotFound
    case emptyCart
    case insufficientStock
    case productUnavailable
    case resourceExhausted
    case serviceUnavailable
    case internalError
    case unknown(String)

    init(code: String) {
        switch code {
        case "UNAUTHENTICATED":     self = .unauthenticated
        case "FORBIDDEN":           self = .forbidden
        case "VALIDATION_ERROR":    self = .validation
        case "NOT_FOUND", "ROUTE_NOT_FOUND": self = .notFound
        case "PROFILE_NOT_FOUND":   self = .profileNotFound
        case "EMPTY_CART":          self = .emptyCart
        case "INSUFFICIENT_STOCK":  self = .insufficientStock
        case "PRODUCT_UNAVAILABLE": self = .productUnavailable
        case "RESOURCE_EXHAUSTED":  self = .resourceExhausted
        case "SERVICE_UNAVAILABLE": self = .serviceUnavailable
        case "INTERNAL_ERROR":      self = .internalError
        default:                    self = .unknown(code)
        }
    }

    var defaultMessage: String {
        switch self {
        case .unauthenticated:
            return "Tu sesión no es válida. Inicia sesión de nuevo."
        case .forbidden:
            return "Tu cuenta no tiene permiso para esta acción."
        case .validation:
            return "Algún dato no tiene un formato válido."
        case .notFound:
            return "No encontramos lo que buscabas."
        case .profileNotFound:
            return "Todavía no completas tu perfil."
        case .emptyCart:
            return "Tu carrito está vacío."
        case .insufficientStock:
            return "No hay suficientes piezas de un producto."
        case .productUnavailable:
            return "Un producto de tu carrito ya no está disponible."
        case .resourceExhausted, .serviceUnavailable:
            return "El servidor está ocupado. Inténtalo en un momento."
        case .internalError:
            return "Ocurrió un error inesperado en el servidor."
        case .unknown(let code):
            return "Error del servidor (\(code))."
        }
    }
}

enum APIError: LocalizedError, Equatable {
    case api(code: APIErrorCode, message: String, status: Int)
    case network(URLError)
    case decoding(String)
    case invalidURL
    case missingToken
    case unexpectedStatus(Int, body: String?)

    var errorDescription: String? {
        switch self {
        case .api(_, let message, _):
            return message
        case .network(let urlError):
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return "Sin conexión a internet. Revisa tu red e inténtalo de nuevo."
            case .timedOut:
                return "La petición tardó demasiado. Inténtalo de nuevo."
            case .cannotFindHost, .cannotConnectToHost:
                return "No se pudo contactar al servidor."
            default:
                return urlError.localizedDescription
            }
        case .decoding(let detail):
            return "No se pudo leer la respuesta del servidor. (\(detail))"
        case .invalidURL:
            return "La URL de la petición no es válida."
        case .missingToken:
            return "Tu sesión no está activa. Inicia sesión de nuevo."
        case .unexpectedStatus(let status, _):
            //Un 404 sin el formato de la API normalmente significa que la función no está desplegada
            if status == 404 {
                return "No se encontró la API de MagiKards. Revisa que esté desplegada y que la URL en ApiConfig sea correcta."
            }
            return "El servidor respondió con un estado inesperado (\(status))."
        }
    }
}

extension APIError {
    var code: APIErrorCode? {
        if case .api(let code, _, _) = self { return code }
        return nil
    }

    var statusCode: Int? {
        switch self {
        case .api(_, _, let status):        return status
        case .unexpectedStatus(let s, _):   return s
        default:                            return nil
        }
    }

    var requiresReauthentication: Bool {
        code == .unauthenticated || self == .missingToken
    }
}
