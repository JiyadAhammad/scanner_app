# Document Scanner App

A Flutter application that scans and extracts structured data from physical cards and bank passbooks using OCR and custom parsing logic.

## Features
- **Card Scanner:** Extracts Card Number, Expiry Date, and Card Holder Name. Card numbers are validated using a custom Luhn algorithm and masked in the UI.
- **Passbook Scanner:** Extracts Account Holder Name, Account Number, and IFSC Code from a bank passbook.
- Custom parsers without reliance on external parsing libraries.
- Handles common OCR misreads (e.g., `O` vs `0`, `I` vs `1`).

## Steps to Run the Project
1. Ensure you have Flutter installed and configured (tested on Flutter stable).
2. Clone this repository or open the project folder.
3. Run `flutter pub get` to install all dependencies.
4. For Android: You may need to ensure your `android/app/build.gradle` uses `minSdkVersion 21` or higher because of the ML Kit dependency.
5. Run the app on a physical device or emulator using `flutter run`.

## Libraries Used
- **`image_picker`**: Used to pick images from the device gallery or capture new ones using the device camera.
- **`google_mlkit_text_recognition`**: Used to perform on-device OCR (Optical Character Recognition) to extract raw text from the selected image.

## Assumptions Made
- The scanned card is a standard 16-digit credit/debit card, although the regex allows 13 to 19 digits.
- Passbook details such as Account Number and IFSC often appear near specific keywords like "A/C", "Account", or "IFSC".
- The user will capture a relatively clear image, though the parser attempts to normalize common OCR errors (like O/0 confusion).
- The cardholder or account holder name typically consists of all capital letters and is often placed on its own line.

## What was skipped and why
- **Advanced UI animations / styling**: Kept the UI functional and clean as per the assignment description, focusing more time on parsing robustness and tests.
- **iOS configuration**: As iOS was marked optional and requires adjusting Podfile and Info.plist configurations that depend on the specific iOS environment, the focus was kept on ensuring Android works out-of-the-box.
- **Complex Address Extraction**: Passbooks often have multi-line addresses which are heavily mixed with branch names. Since it wasn't strictly required, address extraction was skipped to maintain high accuracy on the core required fields.
- **Extensive error recovery**: While basic exceptions are thrown and caught for missing data, a production app might guide the user to rescan specifically missing parts. This was skipped to keep the implementation within the time constraint.

## Tests
The project includes unit tests for the core logic:
- `test/card_parser_test.dart`
- `test/passbook_parser_test.dart`
- `test/luhn_validator_test.dart`

To run the tests:
```bash
flutter test
```
