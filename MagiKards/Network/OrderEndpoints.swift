//
//  OrderEndpoints.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//GET /me/pedidos
struct ListMyOrders: Endpoint {
    typealias Response = RecordList<Order>
    let path = "/me/pedidos"
    let method: HTTPMethod = .get
}

//POST /me/checkout
struct Checkout: Endpoint {
    typealias Response = CheckoutResult
    let paymentMethod: String
    let path = "/me/checkout"
    let method: HTTPMethod = .post
    var body: (any Encodable)? { CheckoutRequest(metodo: paymentMethod) }
}
