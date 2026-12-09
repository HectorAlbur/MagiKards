//
//  Endpoint.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//Describe una petición a la API: ruta, método, query, cuerpo y la respuesta esperada
protocol Endpoint {
    associatedtype Response: Decodable
    var path: String { get }
    var method: HTTPMethod { get }
    var queryItems: [URLQueryItem]? { get }
    var body: (any Encodable)? { get }
    var requiresAuth: Bool { get }
}

extension Endpoint {
    var queryItems: [URLQueryItem]? { nil }
    var body: (any Encodable)? { nil }
    var requiresAuth: Bool { true }
}
