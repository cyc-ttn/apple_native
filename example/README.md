# apple_native example

A small catalogue of the `apple_native` components. The home page lists every
component with the platforms it supports; tapping a row opens a page that
shows the component in its default form, one configured variant, and the
latest value it reported. Rows for components the running platform does not
support are greyed out.

The app is built on `WidgetsApp` and uses neither Material nor Cupertino.

## Running

Needs Xcode 26 or later.

```bash
cd example
flutter run -d ios      # an iOS 26+ simulator or device
flutter run -d macos    # macOS 26+
```

It does not run on other platforms: the components throw `UnsupportedError`
anywhere but iOS 26+ and macOS 26+, and the example has no Android, web,
Windows or Linux runner.
