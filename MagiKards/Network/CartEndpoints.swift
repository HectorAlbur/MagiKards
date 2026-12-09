//
//  CartEndpoints.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//GET /me/carrito
struct GetCart: Endpoint {
    typealias Response = Cart
    let path = "/me/carrito"
    let method: HTTPMethod = .get
}

//PUT /me/carrito
struct UpdateCart: Endpoint {
    typealias Response = Cart
    let items: [CartItem]
    let path = "/me/carrito"
    let method: HTTPMethod = .put
    var body: (any Encodable)? { CartRequest(items: items) }
}
