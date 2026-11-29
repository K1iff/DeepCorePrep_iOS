// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RAGAssessmentApp",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "RAGAssessmentApp",
            targets: ["RAGAssessmentApp"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.0.0"),
        .package(url: "https://github.com/pointfreeco/swift-composable-architecture", from: "1.0.0"),
    ],
    targets: [
        .target(
            name: "RAGAssessmentApp",
            dependencies: [
                .product(name: "Supabase", package: "supabase-swift"),
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ],
            path: "RAGAssessmentApp",
            exclude: [
                "Info.plist",
                "Assets.xcassets",
                "Preview Content"
            ]
        ),
    ]
)