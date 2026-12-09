//
//  ProductDetailPresenter.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol ProductDetailView: AnyObject {
    func manageLoader(_ isLoading: Bool)
    func showErrorMessage(_ message: String)
    func showProduct(_ detail: ProductDetailItem)
    func showQuantity(_ quantity: Int, maximum: Int)
    func showAddedToCart(message: String)
}

struct ProductDetailItem: Equatable {
    let type: String
    let name: String
    let expansion: String
    let price: String
    let condition: String
    let language: String
    let number: String
    let rarity: String
    let stock: String
    let isAvailable: Bool
    let imageURL: URL?
    let placeholderSymbol: String
}

final class ProductDetailPresenter {
    weak var view: ProductDetailView?

    private var product: Product
    private let productRepository: ProductRepositoryProtocol
    private let cartRepository: CartRepositoryProtocol
    private let onAddedToCart: () -> Void
    private var expansionName: String?
    private var quantity = 1

    init(product: Product,
         productRepository: ProductRepositoryProtocol,
         cartRepository: CartRepositoryProtocol,
         onAddedToCart: @escaping () -> Void) {
        self.product = product
        self.productRepository = productRepository
        self.cartRepository = cartRepository
        self.onAddedToCart = onAddedToCart
    }

    func viewDidLoad() {
        render()
        refresh()
    }

    func didChangeQuantity(_ value: Int) {
        quantity = min(max(1, value), maxQuantity)
        view?.showQuantity(quantity, maximum: maxQuantity)
    }

    func didTapAddToCart() {
        guard product.isAvailable else {
            view?.showErrorMessage("Este producto está agotado.")
            return
        }
        view?.manageLoader(true)
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                let cart = try await self.cartRepository.add(productId: self.product.id, quantity: self.quantity)
                self.view?.manageLoader(false)
                self.view?.showAddedToCart(message: "Agregaste \(self.quantity) pieza(s) de \(self.product.nombre). Tienes \(cart.totalPieces) en tu carrito.")
            } catch {
                self.view?.manageLoader(false)
                self.view?.showErrorMessage(error.localizedDescription)
            }
        }
    }

    //Se llama al cerrar la alerta de "agregado": el coordinator regresa a la tienda
    func didConfirmAdded() {
        onAddedToCart()
    }

    private var maxQuantity: Int {
        max(1, min(product.stock, 99))
    }

    //Vuelve a pedir el producto para mostrar el stock actualizado y el nombre de la expansión
    private func refresh() {
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            async let productRequest = self.productRepository.fetchProduct(id: self.product.id)
            async let expansionsRequest = self.productRepository.fetchExpansions()
            if let fresh = try? await productRequest {
                self.product = fresh
            }
            if let expansions = try? await expansionsRequest,
               let expansionId = self.product.expansionId {
                self.expansionName = expansions.first { $0.id == expansionId }?.nombre
            }
            self.render()
        }
    }

    private func render() {
        quantity = min(quantity, maxQuantity)
        let stock: String
        switch product.stock {
        case 0: stock = "Agotado"
        case 1: stock = "1 pieza"
        default: stock = "\(product.stock) piezas"
        }
        view?.showProduct(ProductDetailItem(type: product.tipo.displayName.uppercased(),
                                            name: product.nombre,
                                            expansion: expansionName ?? "Sin expansión",
                                            price: Money.formatted(cents: product.precioCentavos),
                                            condition: product.conditionName,
                                            language: product.languageName,
                                            number: product.numeroCarta ?? "—",
                                            rarity: product.rareza ?? "—",
                                            stock: stock,
                                            isAvailable: product.isAvailable,
                                            imageURL: product.imageURL,
                                            placeholderSymbol: product.tipo.symbolName))
        view?.showQuantity(quantity, maximum: maxQuantity)
    }
}
