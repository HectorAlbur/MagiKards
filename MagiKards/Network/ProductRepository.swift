//
//  ProductRepository.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol ProductRepositoryProtocol {
    /// Catálogo completo (recorre todas las páginas de la API).
    func fetchProducts() async throws -> [Product]
    func fetchProduct(id: String) async throws -> Product
    func fetchExpansions() async throws -> [Expansion]
}

final class ProductRepository: ProductRepositoryProtocol {
    private let client: APIClientProtocol

    init(client: APIClientProtocol) {
        self.client = client
    }

    func fetchProducts() async throws -> [Product] {
        var products: [Product] = []
        var cursor: String? = nil
        //La API pagina de 100 en 100; se piden páginas hasta que no haya nextCursor
        repeat {
            let page = try await client.send(ListProducts(cursor: cursor))
            products += page.items
            cursor = page.nextCursor
        } while cursor != nil
        return products
    }

    func fetchProduct(id: String) async throws -> Product {
        try await client.send(GetProduct(id: id))
    }

    func fetchExpansions() async throws -> [Expansion] {
        try await client.send(ListExpansions()).items
    }
}
