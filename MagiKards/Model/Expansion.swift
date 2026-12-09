//
//  Expansion.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//Expansión del TCG (ej. "Escarlata y Púrpura 151")
struct Expansion: Decodable, Equatable {
    let id: String
    let nombre: String
    let serie: String
    let codigo: String
    let activa: Bool

    private enum RecordKeys: String, CodingKey {
        case id, fields
    }

    private enum FieldKeys: String, CodingKey {
        case nombre, serie, codigo, activa
    }

    init(id: String, nombre: String, serie: String, codigo: String, activa: Bool) {
        self.id = id
        self.nombre = nombre
        self.serie = serie
        self.codigo = codigo
        self.activa = activa
    }

    init(from decoder: any Decoder) throws {
        let record = try decoder.container(keyedBy: RecordKeys.self)
        let fields = try record.nestedContainer(keyedBy: FieldKeys.self, forKey: .fields)
        id = try record.decode(String.self, forKey: .id)
        nombre = try fields.decode(String.self, forKey: .nombre)
        serie = try fields.decodeIfPresent(String.self, forKey: .serie) ?? ""
        codigo = try fields.decodeIfPresent(String.self, forKey: .codigo) ?? ""
        activa = try fields.decodeIfPresent(Bool.self, forKey: .activa) ?? true
    }
}
