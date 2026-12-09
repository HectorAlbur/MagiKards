//
//  UserProfile.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//Perfil del entrenador (colección "usuarios"). Su id es el UID del usuario.
struct UserProfile: Decodable, Equatable {
    let id: String
    let nombre: String
    let apellidos: String?
    let nombreEntrenador: String?
    let email: String

    var fullName: String {
        [nombre, apellidos ?? ""].joined(separator: " ").trimmingCharacters(in: .whitespaces)
    }

    private enum RecordKeys: String, CodingKey {
        case id, fields
    }

    private enum FieldKeys: String, CodingKey {
        case nombre, apellidos, nombreEntrenador, email
    }

    init(id: String, nombre: String, apellidos: String?, nombreEntrenador: String?, email: String) {
        self.id = id
        self.nombre = nombre
        self.apellidos = apellidos
        self.nombreEntrenador = nombreEntrenador
        self.email = email
    }

    init(from decoder: any Decoder) throws {
        let record = try decoder.container(keyedBy: RecordKeys.self)
        let fields = try record.nestedContainer(keyedBy: FieldKeys.self, forKey: .fields)
        id = try record.decode(String.self, forKey: .id)
        nombre = try fields.decode(String.self, forKey: .nombre)
        apellidos = try fields.decodeIfPresent(String.self, forKey: .apellidos)
        nombreEntrenador = try fields.decodeIfPresent(String.self, forKey: .nombreEntrenador)
        email = try fields.decodeIfPresent(String.self, forKey: .email) ?? ""
    }
}

//Cuerpo de PUT /me
struct UserProfileRequest: Encodable, Equatable {
    let nombre: String
    let apellidos: String?
    let nombreEntrenador: String?
}
