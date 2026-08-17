import Foundation

struct Greeter {
    let name: String
    func greet() -> String {
        return "Hello, \(name)!"
    }
}

let g = Greeter(name: "marlin")
print(g.greet())
