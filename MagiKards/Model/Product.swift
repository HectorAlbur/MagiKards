//
//  Product.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

enum ProductType: String, Decodable {
    case carta, sobre, etb, caja, accesorio

    var displayName: String {
        switch self {
        case .carta: return "Carta"
        case .sobre: return "Sobre"
        case .etb: return "Elite Trainer Box"
        case .caja: return "Caja"
        case .accesorio: return "Accesorio"
        }
    }

    //Ícono de SF Symbols para cuando el producto no tiene imagen
    var symbolName: String {
        switch self {
        case .carta: return "rectangle.portrait.fill"
        case .sobre: return "envelope.fill"
        case .etb, .caja: return "shippingbox.fill"
        case .accesorio: return "sparkles"
        }
    }
}

//Producto del catálogo. La API lo regresa como { "id": "...", "fields": { ... } }
struct Product: Decodable, Equatable {
    let id: String
    let nombre: String
    let sku: String
    let tipo: ProductType
    let expansionId: String?
    /// Precio **en centavos**: 15000 = $150.00
    let precioCentavos: Int
    let stock: Int
    let idioma: String
    let condicion: String
    let activo: Bool
    let numeroCarta: String?
    let rareza: String?
    let imagenUrl: String?

    var isAvailable: Bool { activo && stock > 0 }

    var imageURL: URL? {
        imagenUrl.flatMap(URL.init(string:))
    }

    var languageName: String {
        switch idioma {
        case "es": return "Español"
        case "en": return "Inglés"
        case "ja": return "Japonés"
        case "no_aplica": return "—"
        default: return "Otro"
        }
    }

    var conditionName: String {
        switch condicion {
        case "sellado": return "Sellado"
        case "near_mint": return "Near Mint"
        case "lightly_played": return "Lightly Played"
        case "moderately_played": return "Moderately Played"
        case "heavily_played": return "Heavily Played"
        case "damaged": return "Dañada"
        default: return "—"
        }
    }

    private enum RecordKeys: String, CodingKey {
        case id, fields
    }

    private enum FieldKeys: String, CodingKey {
        case nombre, sku, tipo, expansionId, precioCentavos, stock, idioma, condicion, activo, numeroCarta, rareza, imagenUrl
    }

    init(id: String, nombre: String, sku: String, tipo: ProductType, expansionId: String?,
         precioCentavos: Int, stock: Int, idioma: String, condicion: String, activo: Bool,
         numeroCarta: String? = nil, rareza: String? = nil, imagenUrl: String? = nil) {
        self.id = id
        self.nombre = nombre
        self.sku = sku
        self.tipo = tipo
        self.expansionId = expansionId
        self.precioCentavos = precioCentavos
        self.stock = stock
        self.idioma = idioma
        self.condicion = condicion
        self.activo = activo
        self.numeroCarta = numeroCarta
        self.rareza = rareza
        self.imagenUrl = imagenUrl
    }

    init(from decoder: any Decoder) throws {
        let record = try decoder.container(keyedBy: RecordKeys.self)
        let fields = try record.nestedContainer(keyedBy: FieldKeys.self, forKey: .fields)
        id = try record.decode(String.self, forKey: .id)
        nombre = try fields.decode(String.self, forKey: .nombre)
        sku = try fields.decode(String.self, forKey: .sku)
        tipo = (try? fields.decode(ProductType.self, forKey: .tipo)) ?? .accesorio
        expansionId = try fields.decodeIfPresent(String.self, forKey: .expansionId)
        precioCentavos = try fields.decode(Int.self, forKey: .precioCentavos)
        stock = try fields.decode(Int.self, forKey: .stock)
        idioma = try fields.decodeIfPresent(String.self, forKey: .idioma) ?? "otro"
        condicion = try fields.decodeIfPresent(String.self, forKey: .condicion) ?? "no_aplica"
        activo = try fields.decodeIfPresent(Bool.self, forKey: .activo) ?? false
        numeroCarta = try fields.decodeIfPresent(String.self, forKey: .numeroCarta)
        rareza = try fields.decodeIfPresent(String.self, forKey: .rareza)
        imagenUrl = try fields.decodeIfPresent(String.self, forKey: .imagenUrl)
    }
}
