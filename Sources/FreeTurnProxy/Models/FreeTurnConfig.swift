import Foundation

// Runtime-конфигурация активного туннеля. Единая точка сборки CoreConfig
// из неё — CoreConfigBuilder.
struct FreeTurnConfig {
    var config: SavedConfig

    var peer: String { config.peer }
}
