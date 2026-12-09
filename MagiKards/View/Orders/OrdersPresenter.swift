//
//  OrdersPresenter.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

protocol OrdersView: AnyObject {
    func manageLoader(_ isLoading: Bool)
    func showErrorMessage(_ message: String)
    func showOrders(_ items: [OrderItemViewData])
    func showOrderDetail(title: String, message: String)
}

struct OrderItemViewData: Equatable {
    let title: String
    let date: String
    let detail: String
    let total: String
}

final class OrdersPresenter {
    weak var view: OrdersView?

    private let orderRepository: OrderRepositoryProtocol
    private var orders: [Order] = []

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd/MM/yyyy HH:mm"
        return formatter
    }()

    init(orderRepository: OrderRepositoryProtocol) {
        self.orderRepository = orderRepository
    }

    func viewDidLoad() {
        view?.manageLoader(true)
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            do {
                self.orders = try await self.orderRepository.fetchMyOrders()
                self.view?.showOrders(self.orders.map(Self.viewData(from:)))
                self.view?.manageLoader(false)
            } catch {
                self.view?.manageLoader(false)
                self.view?.showErrorMessage(error.localizedDescription)
            }
        }
    }

    //Al tocar un pedido se muestran sus productos
    func didSelectItem(at index: Int) {
        guard orders.indices.contains(index) else { return }
        let order = orders[index]
        let lines = order.items.map {
            "\($0.cantidad) × \($0.nombre) — \(Money.formatted(cents: $0.precioUnitarioCentavos * $0.cantidad))"
        }
        let message = (lines + ["Envío — \(Money.formatted(cents: order.envioCentavos))",
                                "Total — \(Money.formatted(cents: order.totalCentavos))"]).joined(separator: "\n")
        view?.showOrderDetail(title: Self.folio(of: order), message: message)
    }

    private static func folio(of order: Order) -> String {
        "Pedido #\(order.id.prefix(8).uppercased())"
    }

    private static func viewData(from order: Order) -> OrderItemViewData {
        let pieces = order.totalPieces == 1 ? "1 pieza" : "\(order.totalPieces) piezas"
        return OrderItemViewData(title: folio(of: order),
                                 date: order.date.map(dateFormatter.string(from:)) ?? order.fecha,
                                 detail: "\(pieces) · \(order.statusName)",
                                 total: Money.formatted(cents: order.totalCentavos))
    }
}
