//
//  ApiConfig.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//Configuración de la API de MagiKards (Cloud Functions de la carpeta firebase-crud-api)
struct ApiConfig {
    let baseURL: URL
    let timeout: TimeInterval
    let isLoggingEnabled: Bool

    init(baseURL: URL,
         timeout: TimeInterval = 30,
         isLoggingEnabled: Bool = ApiConfig.isDebugBuild) {
        self.baseURL = baseURL
        self.timeout = timeout
        self.isLoggingEnabled = isLoggingEnabled
    }
}

extension ApiConfig {
    static let projectId = "magikards-3a20b"
    static let region = "us-central1"

    //Si al desplegar el CLI de Firebase imprime otra URL, cámbiala aquí
    static var production: ApiConfig {
        ApiConfig(
            baseURL: URL(string: "https://\(region)-\(projectId).cloudfunctions.net/api")!)
    }

    static var isDebugBuild: Bool {
    #if DEBUG
        return true
    #else
        return false
    #endif
    }
}
