//
//  JSONCoding.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

extension JSONEncoder {
    static var magikards: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .useDefaultKeys
        return encoder
    }
}

extension JSONDecoder {
    static var magikards: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .useDefaultKeys
        return decoder
    }
}

//Para endpoints cuya respuesta no nos interesa
struct EmptyResponse: Decodable {
    init() {}
    init(from decoder: any Decoder) throws {}
}

//Permite mandar cualquier Encodable como cuerpo de la petición
struct AnyEncodable: Encodable {
    private let encodeTo: (Encoder) throws -> Void

    init(_ wrapped: any Encodable) {
        self.encodeTo = wrapped.encode
    }

    func encode(to encoder: any Encoder) throws {
        try encodeTo(encoder)
    }
}

//Todas las respuestas de la API vienen así: { "success": true, "data": ..., "error": null }
struct APIEnvelope<T: Decodable>: Decodable {
    let success: Bool
    let data: T?
    let error: APIErrorPayload?
}

struct APIErrorPayload: Decodable {
    let code: String
    let message: String
}

//Las listas vienen como { "items": [...], "nextCursor": "..." }
struct RecordList<T: Decodable>: Decodable {
    let items: [T]
    let nextCursor: String?
}
