//
//  Order.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

struct OrderItem: Decodable, Equatable {
    let productoId: String
    let nombre: String
    let cantidad: Int
    let precioUnitarioCentavos: Int
}

//Pedido (colección "pedidos"). Se crea en POST /me/checkout
struct Order: Decodable, Equatable {
    let id: String
    let items: [OrderItem]
    let envioCentavos: Int
    let totalCentavos: Int
    let estado: String
    /// Fecha en formato ISO 8601, la pone el servidor
    let fecha: String

    var totalPieces: Int {
        items.reduce(0) { $0 + $1.cantidad }
    }

    var date: Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: fecha) ?? ISO8601DateFormatter().date(from: fecha)
    }

    var statusName: String {
        switch estado {
        case "pendiente": return "Pendiente"
        case "confirmado": return "Confirmado"
        case "enviado": return "Enviado"
        case "entregado": return "Entregado"
        case "cancelado": return "Cancelado"
        default: return estado.capitalized
        }
    }

    private enum RecordKeys: String, CodingKey {
        case id, fields
    }

    private enum FieldKeys: String, CodingKey {
        case items, envioCentavos, totalCentavos, estado, fecha
    }

    init(from decoder: any Decoder) throws {
        let record = try decoder.container(keyedBy: RecordKeys.self)
        let fields = try record.nestedContainer(keyedBy: FieldKeys.self, forKey: .fields)
        id = try record.decode(String.self, forKey: .id)
        items = try fields.decode([OrderItem].self, forKey: .items)
        envioCentavos = try fields.decode(Int.self, forKey: .envioCentavos)
        totalCentavos = try fields.decode(Int.self, forKey: .totalCentavos)
        estado = try fields.decode(String.self, forKey: .estado)
        fecha = try fields.decodeIfPresent(String.self, forKey: .fecha) ?? ""
    }
}

//Pago simulado que acompaña al pedido (colección "pagos")
struct Payment: Decodable, Equatable {
    let id: String
    let importeCentavos: Int
    let metodo: String
    let estado: String
    let referencia: String?

    private enum RecordKeys: String, CodingKey {
        case id, fields
    }

    private enum FieldKeys: String, CodingKey {
        case importeCentavos, metodo, estado, referencia
    }

    init(from decoder: any Decoder) throws {
        let record = try decoder.container(keyedBy: RecordKeys.self)
        let fields = try record.nestedContainer(keyedBy: FieldKeys.self, forKey: .fields)
        id = try record.decode(String.self, forKey: .id)
        importeCentavos = try fields.decode(Int.self, forKey: .importeCentavos)
        metodo = try fields.decode(String.self, forKey: .metodo)
        estado = try fields.decode(String.self, forKey: .estado)
        referencia = try fields.decodeIfPresent(String.self, forKey: .referencia)
    }
}

//Respuesta de POST /me/checkout
struct CheckoutResult: Decodable, Equatable {
    let pedido: Order
    let pago: Payment
}

//Cuerpo de POST /me/checkout
struct CheckoutRequest: Encodable, Equatable {
    let metodo: String
}
