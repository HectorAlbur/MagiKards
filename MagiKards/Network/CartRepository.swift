//
//  CartRepository.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol CartRepositoryProtocol {
    func fetchCart() async throws -> Cart
    /// Reemplaza todos los productos del carrito.
    func save(items: [CartItem]) async throws -> Cart
    /// Suma `quantity` piezas del producto (o lo agrega si no estaba).
    func add(productId: String, quantity: Int) async throws -> Cart
    /// Cambia la cantidad de un producto; con 0 lo quita del carrito.
    func setQuantity(productId: String, quantity: Int) async throws -> Cart
    func remove(productId: String) async throws -> Cart
}

final class CartRepository: CartRepositoryProtocol {
    private let client: APIClientProtocol

    init(client: APIClientProtocol) {
        self.client = client
    }

    func fetchCart() async throws -> Cart {
        let cart = try await client.send(GetCart())
        notifyChange(cart)
        return cart
    }

    func save(items: [CartItem]) async throws -> Cart {
        let cart = try await client.send(UpdateCart(items: items))
        notifyChange(cart)
        return cart
    }

    func add(productId: String, quantity: Int) async throws -> Cart {
        var items = try await fetchCart().items
        if let index = items.firstIndex(where: { $0.productoId == productId }) {
            items[index].cantidad += quantity
        } else {
            items.append(CartItem(productoId: productId, cantidad: quantity))
        }
        return try await save(items: items)
    }

    func setQuantity(productId: String, quantity: Int) async throws -> Cart {
        var items = try await fetchCart().items
        if quantity <= 0 {
            items.removeAll { $0.productoId == productId }
        } else if let index = items.firstIndex(where: { $0.productoId == productId }) {
            items[index].cantidad = quantity
        } else {
            items.append(CartItem(productoId: productId, cantidad: quantity))
        }
        return try await save(items: items)
    }

    func remove(productId: String) async throws -> Cart {
        try await setQuantity(productId: productId, quantity: 0)
    }
    
    //Avisa a las pestañas que cambió el carrito (para el badge con el número de piezas)
    private func notifyChange(_ cart: Cart) {
        NotificationCenter.default.post(name: .cartDidChange,
                                        object: nil,
                                        userInfo: [CartNotificationKey.totalPieces: cart.totalPieces])
    }
}

extension Notification.Name {
    static let cartDidChange = Notification.Name("MagiKards.cartDidChange")
}

enum CartNotificationKey {
    static let totalPieces = "totalPieces"
}
