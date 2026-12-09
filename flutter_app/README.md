# MarkItDown Desktop for macOS

A Flutter desktop interface for the MarkItDown Python converter in this repository.

## Requirements

- macOS
- Flutter SDK (stable)
- Xcode command-line tools
- Python 3.10–3.14

## First-time setup

From the repository root:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -e 'packages/markitdown[all]'
```

Install Flutter packages and generate the macOS runner:

```bash
cd flutter_app
flutter create --platforms=macos .
flutter pub get
flutter run -d macos
```

The app starts the `python3` executable and invokes `python3 -m markitdown` for each selected file. Activate the same Python environment before launching Flutter so the app can find the MarkItDown installation:

```bash
source ../.venv/bin/activate
flutter run -d macos
```

## Features

- Select multiple documents for batch conversion.
- Convert using the MarkItDown engine from this repository.
- Preview the generated Markdown.
- Save the output as a `.md` file or copy it to the clipboard.
- Follows the system light/dark appearance.

The converter supports the file types and optional integrations documented in the root MarkItDown README. Cloud-backed features may require credentials and can incur charges.

## Notes

This UI invokes the local Python CLI, so Python and the MarkItDown dependencies must be installed on the Mac. It does not upload selected documents to a hosted service. For a distributable sandboxed macOS app, configure the generated Xcode target's file access entitlements and bundle a managed Python runtime.
