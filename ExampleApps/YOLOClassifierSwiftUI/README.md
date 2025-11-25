# YOLO Classifier SwiftUI Example

This sample shows how to run an Ultralytics YOLO classification Core ML model inside a minimalist SwiftUI app. It relies on the local `YOLO` Swift package that ships with this repository and demonstrates:

- Loading a `.mlpackage` classification model (e.g., `yolo11n-cls.mlpackage`) from the main bundle.
- Picking a still image from the photo library with `PhotosPicker`.
- Running synchronous inference on the selected `UIImage`.
- Displaying the annotated image (if the model produces one) plus top-1 and top-5 class predictions with confidence scores.

## Prerequisites

1. Export or download a YOLO classification model as `.mlpackage`. You can use the Ultralytics Python API:

   ```python
   from ultralytics import YOLO

   model = YOLO("yolo11n-cls.pt")
   model.export(format="coreml")  # produces yolo11n-cls.mlpackage
   ```

2. Drag the `.mlpackage` into the Xcode project navigator and ensure it is added to the `YOLOClassifierSwiftUI` target (folder references preferred).
3. Update the `YOLO("yolo11n-cls", task: .classify)` call in `ContentView.swift` if you used a different model name.

## Running the App

1. Open `ExampleApps/YOLOClassifierSwiftUI/YOLOClassifierSwiftUI.xcodeproj`.
2. Select your development team under *Signing & Capabilities*.
3. Build and run on a physical device (Core ML classification works on simulator, but photo access is best validated on-device).
4. Tap **Pick Photo**, choose an image, and observe the displayed predictions.

## Testing

- Unit tests live in `YOLOClassifierSwiftUITests`. By default they skip Core ML dependent checks; set `SKIP_MODEL_TESTS = false` and add the `.mlpackage` to run the full suite.
- UI smoke tests live in `YOLOClassifierSwiftUIUITests`.

## Notes

- Large `.mlpackage` files are intentionally excluded from source control. Keep your models in a local folder and add them through Xcode when needed.
- The sample keeps the UI purposely simple so you can focus on wiring up the model. Extend it with your own presentation or workflows as needed.
