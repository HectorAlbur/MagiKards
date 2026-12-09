//
//  OrderRepository.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol OrderRepositoryProtocol {
    /// Pedidos del usuario, del más reciente al más antiguo.
    func fetchMyOrders() async throws -> [Order]
    /// Compra todo lo que hay en el carrito con un pago simulado.
    func checkout() async throws -> CheckoutResult
}

final class OrderRepository: OrderRepositoryProtocol {
    private let client: APIClientProtocol

    init(client: APIClientProtocol) {
        self.client = client
    }

    func fetchMyOrders() async throws -> [Order] {
        try await client.send(ListMyOrders()).items
    }

    func checkout() async throws -> CheckoutResult {
        try await client.send(Checkout(paymentMethod: "simulado"))
    }
}
