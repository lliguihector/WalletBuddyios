//
//  Beacon.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/18/26.
//
//Equatable allows you to compare two instances of a type
/*struct User: Equatable {
    let id: String
    let name: String
}

let user1 = User(id: "123", name: "John")
let user2 = User(id: "123", name: "John")
print(user1 == user2) // true*/

import Foundation


struct Beacon: Codable, Identifiable, Equatable, Hashable{
    let id: String
    let serialNumber: String
    let major: Int
    let minor: Int
    let name: String?
    let icon: String?
    let status: String
    
    
    enum CodingKeys: String, CodingKey{
        case id = "_id"
        case serialNumber, major, minor, name, icon, status
    }
    
}



