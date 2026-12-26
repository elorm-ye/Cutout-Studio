package com.cutoutstudio.cutout_studio;

import android.app.Activity;
import android.app.Instrumentation;
import android.os.Bundle;
import ai.onnxruntime.OnnxTensor;
import ai.onnxruntime.OrtEnvironment;
import ai.onnxruntime.OrtSession;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.nio.FloatBuffer;
import java.util.Collections;

/** Exercises the same bundled ONNX model and JNI path in the actual release APK. */
public final class CutoutSmokeRunner extends Instrumentation {
    @Override public void onCreate(Bundle arguments) {
        super.onCreate(arguments);
        start();
    }

    @Override public void onStart() {
        Bundle result = new Bundle();
        try {
            byte[] modelBytes;
            try (InputStream in = getTargetContext().getAssets().open("u2netp.onnx");
                 ByteArrayOutputStream out = new ByteArrayOutputStream()) {
                byte[] buffer = new byte[8192];
                int count;
                while ((count = in.read(buffer)) != -1) {
                    out.write(buffer, 0, count);
                }
                modelBytes = out.toByteArray();
            }
            OrtEnvironment env = OrtEnvironment.getEnvironment();
            int size = 320 * 320;
            float[] rgb = new float[3 * size];
            float[] mean = {.485f, .456f, .406f};
            float[] std = {.229f, .224f, .225f};
            for (int i = 0; i < size; i++) {
                int x = i % 320, y = i / 320;
                boolean foreground = x >= 80 && x < 240 && y >= 80 && y < 240;
                for (int c = 0; c < 3; c++) {
                    float value = foreground ? (c == 0 ? .8f : .2f) : .95f;
                    rgb[c * size + i] = (value - mean[c]) / std[c];
                }
            }
            try (OrtSession.SessionOptions options = new OrtSession.SessionOptions()) {
                options.setIntraOpNumThreads(2);
                try (OrtSession session = env.createSession(modelBytes, options);
                     OnnxTensor tensor = OnnxTensor.createTensor(
                         env, FloatBuffer.wrap(rgb), new long[]{1, 3, 320, 320})) {
                    // Run a batch of three sequential images, as the Android UI does.
                    for (int i = 0; i < 3; i++) {
                        try (OrtSession.Result output = session.run(
                            Collections.singletonMap(session.getInputNames().iterator().next(), tensor),
                            Collections.singleton(session.getOutputNames().iterator().next()))) {
                            FloatBuffer mask = ((OnnxTensor) output.get(0)).getFloatBuffer();
                            if (mask.remaining() != size) throw new AssertionError("Unexpected mask size");
                            while (mask.hasRemaining()) {
                                if (!Float.isFinite(mask.get())) throw new AssertionError("Invalid mask");
                            }
                        }
                    }
                }
            }
            result.putString("stream", "\nCUTOUT_INFERENCE_OK\n");
            finish(Activity.RESULT_OK, result);
        } catch (Throwable failure) {
            result.putString("stream", "\nCUTOUT_INFERENCE_FAILED: " + failure + "\n");
            finish(Activity.RESULT_CANCELED, result);
        }
    }
}
