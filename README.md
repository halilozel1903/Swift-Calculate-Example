# Swift Calculator

[![CI](https://github.com/halilozel1903/Swift-Calculate-Example/actions/workflows/ci.yml/badge.svg)](https://github.com/halilozel1903/Swift-Calculate-Example/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
![iOS 26+](https://img.shields.io/badge/iOS-26%2B-000000?logo=apple&logoColor=white)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

A calculator for iPhone and iPad with scientific functions and a history, written in SwiftUI.

| Portrait | History | Scientific keys in landscape |
| :---: | :---: | :---: |
| <img src="docs/screenshots/portrait.png" width="220" alt="Portrait"> | <img src="docs/screenshots/history.png" width="220" alt="History"> | <img src="docs/screenshots/landscape.png" width="220" alt="Scientific keys in landscape"> |

## Features

- Addition, subtraction, multiplication, division, percent and sign change.
- Scientific functions in landscape and on the iPad: √, x², 1/x, xⁿ, eˣ, 10ˣ, sin, cos, tan, ln, log, π and e. Angles are in radians.
- Calculates with the exact number, not with the rounded one on the display: 1 ÷ 3 × 3 is 1.
- A history that stays when you close the app. Tap an entry to continue with its result.
- Copy the result with the button, the menu or a double tap.
- Decimal separator of your region, clear messages for errors such as a division by zero, haptic feedback, Dynamic Type and VoiceOver.

## Run it

Open `Calculator.xcodeproj` in Xcode 26 or later, choose a simulator and press Run.

## How it is built

| Part | What it does |
|---|---|
| [`CalculatorEngine`](Calculator/Models/CalculatorEngine.swift) | Reads numbers, calculates and formats. A value without any UI, with typed errors: `throws(CalculatorError)` |
| [`CalculatorViewModel`](Calculator/ViewModels/CalculatorViewModel.swift) | Turns key presses into calculations: the display, the waiting operation and the history |
| [`CalculationHistoryStore`](Calculator/Models/CalculationHistoryStore.swift) | Saves the last 50 results in `UserDefaults` |
| [`CalculatorView`](Calculator/Views/CalculatorView.swift), [`KeypadView`](Calculator/Views/KeypadView.swift) | The layouts for portrait, landscape and iPad |

The project uses Swift 6 language mode with `MainActor` as the default isolation, so only the models are marked `nonisolated`.

## Tests

- [`CalculatorTests`](CalculatorTests) tests the engine, the keypad and the history with Swift Testing. Run them with Command-U.
- [`.github/ui-tests`](.github/ui-tests/Tests) uses the app in the simulator, in portrait and landscape. The screenshots on this page come from there.
- CI also runs SwiftLint.

## Contributing

Issues and pull requests are welcome.

If this project helps you, you can [buy me a coffee](https://www.buymeacoffee.com/halilozel1903).

## License

The code is available under the [MIT License](LICENSE).
