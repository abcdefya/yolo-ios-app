// Ultralytics 🚀 AGPL-3.0 License - https://ultralytics.com/license

//  This file is part of the Example Apps of Ultralytics YOLO Package, providing a SwiftUI example for single image classification.
//  Licensed under AGPL-3.0. For commercial use, refer to Ultralytics licensing: https://ultralytics.com/license
//  Access the source code: https://github.com/ultralytics/yolo-ios-app
//
//  The ContentView demonstrates how to implement static image classification using YOLO models in SwiftUI.
//  It provides a user interface with a PhotosPicker for selecting images from the device's photo library
//  and displays both the original image and the resulting top-1/top-5 class predictions. The example shows
//  how to initialize a YOLO classification model, load images from the photo picker, handle image
//  orientation correction, and run inference on the selected image. This pattern can be adapted for other
//  model types by changing the task parameter and model name during initialization.

import PhotosUI
import SwiftUI
import YOLO

/// A SwiftUI view that demonstrates single-image classification using the YOLO framework.
struct ContentView: View {
  @State private var selectedItem: PhotosPickerItem?
  @State private var inputImage: UIImage?
  @State private var yoloResult: YOLOResult?
  @State private var isRunningInference = false
  @State private var inferenceError: String?

  /// Replace `yolo11n-cls` with the name of the `.mlpackage` you add to the project.
  let yolo = YOLO("yolo11n-cls", task: .classify)

  var body: some View {
    ScrollView {
      VStack(spacing: 24) {
        Group {
          if let annotated = yoloResult?.annotatedImage {
            Image(uiImage: annotated)
              .resizable()
              .scaledToFit()
          } else if let input = inputImage {
            Image(uiImage: input)
              .resizable()
              .scaledToFit()
          } else {
            Text("Select an image to classify with YOLO")
              .foregroundStyle(.secondary)
              .frame(maxWidth: .infinity, minHeight: 200)
          }
        }
        .frame(maxWidth: .infinity)

        classificationSummary

        if let error = inferenceError {
          Text(error)
            .font(.footnote)
            .foregroundStyle(.red)
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        PhotosPicker(
          selection: $selectedItem,
          matching: .images,
          photoLibrary: .shared()
        ) {
          HStack(spacing: 12) {
            if isRunningInference {
              ProgressView()
            }
            Text(isRunningInference ? "Running inference..." : "Pick Photo")
          }
          .frame(maxWidth: .infinity)
          .padding()
          .foregroundColor(.white)
          .background(isRunningInference ? Color.gray : Color.blue)
          .cornerRadius(12)
        }
        .disabled(isRunningInference)
        .onChange(of: selectedItem) { newItem in
          Task {
            guard let newItem = newItem,
              let data = try? await newItem.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data)
            else { return }

            let correctedImage = getCorrectOrientationUIImage(uiImage: uiImage)

            await MainActor.run {
              inputImage = correctedImage
              isRunningInference = true
              inferenceError = nil
            }

            let result = yolo(correctedImage, returnAnnotatedImage: false)

            await MainActor.run {
              yoloResult = result
              isRunningInference = false
              inferenceError = result.probs == nil ? "No classification probabilities returned." : nil
            }
          }
        }
      }
      .padding()
    }
  }

  private var classificationSummary: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Classification Result")
        .font(.headline)

      if let probs = yoloResult?.probs {
        VStack(alignment: .leading, spacing: 8) {
          Text("Top prediction: \(probs.top1)")
            .font(.title3)
            .bold()
          Text("Confidence: \(String(format: "%.1f%%", probs.top1Conf * 100))")
            .font(.subheadline)
            .foregroundStyle(.secondary)

          if !probs.top5.isEmpty {
            Divider()
            Text("Top 5")
              .font(.subheadline)
              .foregroundStyle(.secondary)

            ForEach(Array(probs.top5.enumerated()), id: \.offset) { item in
              let confidence = probs.top5Confs.indices.contains(item.offset) ? probs.top5Confs[item.offset] : 0
              Text("\(item.offset + 1). \(item.element) — \(String(format: "%.1f%%", confidence * 100))")
                .font(.footnote)
            }
          }
        }
      } else if isRunningInference {
        Text("Running classification...")
          .foregroundStyle(.secondary)
      } else {
        Text("Pick an image to view classification results.")
          .foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding()
    .background(Color(UIColor.secondarySystemBackground))
    .clipShape(RoundedRectangle(cornerRadius: 16))
  }
}

/// Corrects the orientation of an image to ensure proper processing by the YOLO model.
///
/// Images from the photo library might have orientation metadata rather than correctly oriented pixels.
/// This function ensures the image is properly oriented for processing by the YOLO model.
///
/// - Parameter uiImage: The input image that may have incorrect orientation metadata.
/// - Returns: A new UIImage with the correct orientation for processing.
func getCorrectOrientationUIImage(uiImage: UIImage) -> UIImage {
  var newImage = UIImage()
  let ciContext = CIContext()
  switch uiImage.imageOrientation.rawValue {
  case 1:
    guard let orientedCIImage = CIImage(image: uiImage)?.oriented(CGImagePropertyOrientation.down),
      let cgImage = ciContext.createCGImage(orientedCIImage, from: orientedCIImage.extent)
    else { return uiImage }

    newImage = UIImage(cgImage: cgImage)
  case 3:
    guard let orientedCIImage = CIImage(image: uiImage)?.oriented(CGImagePropertyOrientation.right),
      let cgImage = ciContext.createCGImage(orientedCIImage, from: orientedCIImage.extent)
    else { return uiImage }
    newImage = UIImage(cgImage: cgImage)
  default:
    newImage = uiImage
  }
  return newImage
}
