//
//  UserEndpoints.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import Foundation

//GET /me
struct GetMyProfile: Endpoint {
    typealias Response = UserProfile
    let path = "/me"
    let method: HTTPMethod = .get
}

//PUT /me
struct SaveMyProfile: Endpoint {
    typealias Response = UserProfile
    let request: UserProfileRequest
    let path = "/me"
    let method: HTTPMethod = .put
    var body: (any Encodable)? { request }
}
