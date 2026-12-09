//
//  ProductEndpoints.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//GET /productos?limit=100
struct ListProducts: Endpoint {
    typealias Response = RecordList<Product>
    var cursor: String? = nil
    let path = "/productos"
    let method: HTTPMethod = .get
    var queryItems: [URLQueryItem]? {
        var items = [URLQueryItem(name: "limit", value: "100")]
        if let cursor { items.append(URLQueryItem(name: "cursor", value: cursor)) }
        return items
    }
}

//GET /productos/{id}
struct GetProduct: Endpoint {
    typealias Response = Product
    let id: String
    var path: String { "/productos/" + id.pathEscaped }
    let method: HTTPMethod = .get
}

//GET /expansiones?limit=100
struct ListExpansions: Endpoint {
    typealias Response = RecordList<Expansion>
    let path = "/expansiones"
    let method: HTTPMethod = .get
    var queryItems: [URLQueryItem]? { [URLQueryItem(name: "limit", value: "100")] }
}

extension String {
    /// Evita que un id con caracteres raros rompa la construcción de la URL.
    var pathEscaped: String {
        addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? self
    }
}
