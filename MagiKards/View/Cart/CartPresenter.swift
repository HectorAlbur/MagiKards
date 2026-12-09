//
//  CartPresenter.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol CartView: AnyObject {
    func manageLoader(_ isLoading: Bool)
    func showErrorMessage(_ message: String)
    func showCart(_ items: [CartLineItem], summary: CartSummary)
    func showEmptyCart()
    func confirmCheckout(total: String, pieces: Int)
    func showOrderCompleted(title: String, message: String)
}

//Renglón del carrito ya formateado para la celda
struct CartLineItem: Equatable {
    let productId: String
    let name: String
    let unitPrice: String
    let lineTotal: String
    let quantity: Int
    let maxQuantity: Int
    let isAvailable: Bool
    let imageURL: URL?
    let placeholderSymbol: String
}

struct CartSummary: Equatable {
    let pieces: String
    let subtotal: String
    let shipping: String
    let total: String
    let canCheckout: Bool
}

final class CartPresenter {
    weak var view: CartView?

    /// Envío fijo de $50.00. El total que se cobra lo calcula la API; este valor solo se muestra.
    static let shippingCents = 5000

    private let cartRepository: CartRepositoryProtocol
    private let productRepository: ProductRepositoryProtocol
    private let orderRepository: OrderRepositoryProtocol
    private let onGoShopping: () -> Void
    private let onOrderCompleted: () -> Void

    private var lines: [CartLineItem] = []
    private var totalCents = 0

    init(cartRepository: CartRepositoryProtocol,
         productRepository: ProductRepositoryProtocol,
         orderRepository: OrderRepositoryProtocol,
         onGoShopping: @escaping () -> Void,
         onOrderCompleted: @escaping () -> Void) {
        self.cartRepository = cartRepository
        self.productRepository = productRepository
        self.orderRepository = orderRepository
        self.onGoShopping = onGoShopping
        self.onOrderCompleted = onOrderCompleted
    }

    func viewWillAppear() {
        load()
    }

    func didTapGoShopping() {
        onGoShopping()
    }

    func didChangeQuantity(productId: String, quantity: Int) {
        update { try await self.cartRepository.setQuantity(productId: productId, quantity: quantity) }
    }

    func didRequestDelete(at index: Int) {
        guard lines.indices.contains(index) else { return }
        let productId = lines[index].productId
        update { try await self.cartRepository.remove(productId: productId) }
    }

    func didTapCheckout() {
        guard !lines.isEmpty else { return }
        if lines.contains(where: { !$0.isAvailable }) {
            view?.showErrorMessage("Quita los productos que ya no están disponibles antes de pagar.")
            return
        }
        view?.confirmCheckout(total: Money.formatted(cents: totalCents),
                              pieces: lines.reduce(0) { $0 + $1.quantity })
    }

    //El usuario confirmó: la API crea el pedido, descuenta stock y registra un pago simulado
    func checkoutConfirmed() {
        view?.manageLoader(true)
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                let result = try await self.orderRepository.checkout()
                self.view?.manageLoader(false)
                let folio = String(result.pedido.id.prefix(8)).uppercased()
                self.view?.showOrderCompleted(
                    title: "¡Compra realizada!",
                    message: "Pedido #\(folio) por \(Money.formatted(cents: result.pedido.totalCentavos)).\nReferencia de pago: \(result.pago.referencia ?? "—").\nPuedes verlo en Perfil → Mis pedidos.")
                self.onOrderCompleted()
                self.load()
            } catch {
                self.view?.manageLoader(false)
                self.view?.showErrorMessage(error.localizedDescription)
                //Si faltó stock, recargamos para que se vean las cantidades reales
                self.load()
            }
        }
    }

    private func update(_ operation: @escaping () async throws -> Cart) {
        view?.manageLoader(true)
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                _ = try await operation()
                self.load()
            } catch {
                self.view?.manageLoader(false)
                self.view?.showErrorMessage(error.localizedDescription)
            }
        }
    }

    //Trae el carrito y el catálogo al mismo tiempo para mostrar nombre, precio e imagen de cada producto
    private func load() {
        view?.manageLoader(true)
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                async let cartRequest = self.cartRepository.fetchCart()
                async let productsRequest = self.productRepository.fetchProducts()
                let (cart, products) = try await (cartRequest, productsRequest)
                self.render(cart: cart, products: products)
                self.view?.manageLoader(false)
            } catch {
                self.view?.manageLoader(false)
                self.view?.showErrorMessage(error.localizedDescription)
            }
        }
    }

    private func render(cart: Cart, products: [Product]) {
        let productsById = Dictionary(products.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var subtotal = 0
        lines = cart.items.map { item in
            guard let product = productsById[item.productoId] else {
                return CartLineItem(productId: item.productoId, name: "Producto no disponible",
                                    unitPrice: "Ya no está en la tienda", lineTotal: "—",
                                    quantity: item.cantidad, maxQuantity: item.cantidad,
                                    isAvailable: false, imageURL: nil, placeholderSymbol: "questionmark.square")
            }
            let lineCents = product.precioCentavos * item.cantidad
            subtotal += lineCents
            let isAvailable = product.activo && product.stock >= item.cantidad
            let unit = Money.formatted(cents: product.precioCentavos) + " c/u"
            return CartLineItem(productId: product.id,
                                name: product.nombre,
                                unitPrice: isAvailable ? unit : "\(unit) · solo hay \(product.stock)",
                                lineTotal: Money.formatted(cents: lineCents),
                                quantity: item.cantidad,
                                maxQuantity: max(item.cantidad, min(product.stock, 99)),
                                isAvailable: isAvailable,
                                imageURL: product.imageURL,
                                placeholderSymbol: product.tipo.symbolName)
        }
        guard !lines.isEmpty else {
            totalCents = 0
            view?.showEmptyCart()
            return
        }
        totalCents = subtotal + Self.shippingCents
        let pieces = cart.totalPieces
        view?.showCart(lines, summary: CartSummary(pieces: pieces == 1 ? "1 pieza" : "\(pieces) piezas",
                                                   subtotal: Money.formatted(cents: subtotal),
                                                   shipping: Money.formatted(cents: Self.shippingCents),
                                                   total: Money.formatted(cents: totalCents),
                                                   canCheckout: !lines.contains { !$0.isAvailable }))
    }
}
