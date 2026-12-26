# ONNX Runtime uses JNI to construct Java classes and resolve methods by
# name. R8 cannot infer those references; preserving the native API prevents
# release-only crashes when the first image is processed.
# https://onnxruntime.ai/docs/build/android.html
-keep class ai.onnxruntime.** { *; }
