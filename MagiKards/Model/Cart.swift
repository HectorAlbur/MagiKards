//
//  Cart.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

struct CartItem: Codable, Equatable {
    let productoId: String
    var cantidad: Int
}

//Carrito del usuario. Su id es el UID del usuario.
struct Cart: Decodable, Equatable {
    let id: String
    var items: [CartItem]

    var totalPieces: Int {
        items.reduce(0) { $0 + $1.cantidad }
    }

    private enum RecordKeys: String, CodingKey {
        case id, fields
    }

    private enum FieldKeys: String, CodingKey {
        case items
    }

    init(id: String, items: [CartItem]) {
        self.id = id
        self.items = items
    }

    init(from decoder: any Decoder) throws {
        let record = try decoder.container(keyedBy: RecordKeys.self)
        let fields = try record.nestedContainer(keyedBy: FieldKeys.self, forKey: .fields)
        id = try record.decode(String.self, forKey: .id)
        items = try fields.decodeIfPresent([CartItem].self, forKey: .items) ?? []
    }
}

//Cuerpo de PUT /me/carrito
struct CartRequest: Encodable, Equatable {
    let items: [CartItem]
}
