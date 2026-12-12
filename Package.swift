// swift-tools-version: 6.0
//
//  Package.swift
//  Banners
//
//  Created by Tengiz Kiknadze on 12.12.26.
//

import PackageDescription

let package = Package(
    name: "Banners",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(name: "Banners", targets: ["Banners"]),
    ],
    targets: [
        .target(
            name: "Banners",
            path: "Banners"
        ),
        .testTarget(
            name: "BannersTests",
            dependencies: ["Banners"],
            path: "BannersTests"
        )
    ]
)
