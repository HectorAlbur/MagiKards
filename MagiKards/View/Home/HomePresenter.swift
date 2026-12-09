//
//  HomePresenter.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 19/11/26.
//

import Foundation

protocol HomeView: AnyObject {
    func manageLoader(_ isLoading: Bool)
    func endRefreshing()
    func showErrorMessage(_ message: String)
    func showGreeting(_ text: String)
    func showProducts(_ items: [HomeProductItem], emptyMessage: String)
    func showAddedToCart(_ message: String)
}

//Lo que necesita una celda de la tienda, ya formateado
struct HomeProductItem: Equatable {
    let id: String
    let title: String
    let detail: String
    let price: String
    let stock: String
    let isLowStock: Bool
    let isAvailable: Bool
    let imageURL: URL?
    let placeholderSymbol: String
}

//Filtros del UISegmentedControl de la tienda (mismo orden que en el XIB)
enum ShopFilter: Int {
    case all, cards, sealed, accessories

    func matches(_ product: Product) -> Bool {
        switch self {
        case .all: return true
        case .cards: return product.tipo == .carta
        case .sealed: return [.sobre, .etb, .caja].contains(product.tipo)
        case .accessories: return product.tipo == .accesorio
        }
    }
}

final class HomePresenter {
    weak var view: HomeView?

    private let authRepository: AuthRepositoryProtocol
    private let productRepository: ProductRepositoryProtocol
    private let cartRepository: CartRepositoryProtocol
    private let onSelectProduct: (Product) -> Void

    private var products: [Product] = []
    private var visibleProducts: [Product] = []
    private var expansionNames: [String: String] = [:]
    private var filter: ShopFilter = .all
    private var hasLoadedOnce = false

    init(authRepository: AuthRepositoryProtocol,
         productRepository: ProductRepositoryProtocol,
         cartRepository: CartRepositoryProtocol,
         onSelectProduct: @escaping (Product) -> Void) {
        self.authRepository = authRepository
        self.productRepository = productRepository
        self.cartRepository = cartRepository
        self.onSelectProduct = onSelectProduct
    }

    func viewDidLoad() {
        let name = authRepository.currentUser?.name ?? ""
        view?.showGreeting(name.isEmpty ? "Hola, entrenador" : "Hola, \(name)")
    }

    //Se recarga cada vez que aparece la pantalla para tener el stock al día
    func viewWillAppear() {
        loadCatalog(showLoader: !hasLoadedOnce)
    }

    func didPullToRefresh() {
        loadCatalog(showLoader: false)
    }

    func didChangeFilter(_ index: Int) {
        filter = ShopFilter(rawValue: index) ?? .all
        render()
    }

    func didSelectItem(at index: Int) {
        guard visibleProducts.indices.contains(index) else { return }
        onSelectProduct(visibleProducts[index])
    }

    //Botón "+" de la celda: agrega una pieza al carrito sin entrar al detalle
    func didTapAdd(at index: Int) {
        guard visibleProducts.indices.contains(index) else { return }
        let product = visibleProducts[index]
        guard product.isAvailable else {
            view?.showErrorMessage("\(product.nombre) está agotado.")
            return
        }
        view?.manageLoader(true)
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                let cart = try await self.cartRepository.add(productId: product.id, quantity: 1)
                self.view?.manageLoader(false)
                self.view?.showAddedToCart("\(product.nombre) agregado · \(cart.totalPieces) en tu carrito")
            } catch {
                self.handle(error)
            }
        }
    }

    private func loadCatalog(showLoader: Bool) {
        if showLoader { view?.manageLoader(true) }
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                //Las dos peticiones se hacen al mismo tiempo
                async let productsRequest = self.productRepository.fetchProducts()
                async let expansionsRequest = self.productRepository.fetchExpansions()
                let (products, expansions) = try await (productsRequest, expansionsRequest)

                self.products = products.filter(\.activo).sorted { $0.nombre < $1.nombre }
                self.expansionNames = Dictionary(uniqueKeysWithValues: expansions.map { ($0.id, $0.nombre) })
                self.hasLoadedOnce = true
                self.render()
                self.view?.manageLoader(false)
                self.view?.endRefreshing()
            } catch {
                self.handle(error)
            }
        }
    }

    private func render() {
        visibleProducts = products.filter(filter.matches)
        let emptyMessage = products.isEmpty
            ? "Todavía no hay productos en la tienda."
            : "No hay productos en esta categoría."
        view?.showProducts(visibleProducts.map(item(from:)), emptyMessage: emptyMessage)
    }

    private func item(from product: Product) -> HomeProductItem {
        let expansion = product.expansionId.flatMap { expansionNames[$0] }
        let detail = [product.tipo.displayName, expansion, product.tipo == .carta ? product.conditionName : nil]
            .compactMap { $0 }
            .joined(separator: " · ")
        let stock: String
        switch product.stock {
        case 0: stock = "Agotado"
        case 1...3: stock = "¡Últimas \(product.stock) piezas!"
        default: stock = "\(product.stock) disponibles"
        }
        return HomeProductItem(id: product.id,
                               title: product.nombre,
                               detail: detail,
                               price: Money.formatted(cents: product.precioCentavos),
                               stock: stock,
                               isLowStock: product.stock <= 3,
                               isAvailable: product.isAvailable,
                               imageURL: product.imageURL,
                               placeholderSymbol: product.tipo.symbolName)
    }

    private func handle(_ error: Error) {
        view?.manageLoader(false)
        view?.endRefreshing()
        view?.showErrorMessage(error.localizedDescription)
    }
}
