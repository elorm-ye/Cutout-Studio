"""Fail CI if R8 strips ONNX Runtime classes needed by its native JNI code."""
import argparse
import struct
import zipfile


def dex_classes(data):
    """Read actual class definitions, not just descriptor references."""
    if not data.startswith(b"dex\n"):
        raise ValueError("Unexpected DEX format")

    def uint(offset):
        return struct.unpack_from("<I", data, offset)[0]

    strings = uint(0x3C)
    types = uint(0x44)

    def descriptor(type_index):
        offset = uint(strings + 4 * uint(types + 4 * type_index))
        # Skip the ULEB128 encoded UTF-16 length. Class names here are ASCII.
        while data[offset] & 0x80:
            offset += 1
        offset += 1
        return data[offset:data.index(b"\0", offset)].decode("utf-8", "replace")

    class_count, class_offset = uint(0x60), uint(0x64)
    return {descriptor(uint(class_offset + i * 32)) for i in range(class_count)}


def check(apk):
    required = {
        "Lai/onnxruntime/" + cls + ";"
        for cls in (
            "TensorInfo", "NodeInfo", "OnnxTensor", "OnnxValue",
            "OrtEnvironment", "OrtSession", "OrtSession$Result",
            "OrtSession$SessionOptions", "OrtException",
        )
    }
    with zipfile.ZipFile(apk) as archive:
        classes = set()
        for name in archive.namelist():
            if name.startswith("classes") and name.endswith(".dex"):
                classes.update(dex_classes(archive.read(name)))
        missing = required - classes
        if missing:
            raise SystemExit("Missing ONNX Runtime JNI classes: " + ", ".join(sorted(missing)))
        for abi in ("arm64-v8a", "armeabi-v7a", "x86_64"):
            for library in ("libonnxruntime.so", "libonnxruntime4j_jni.so"):
                if f"lib/{abi}/{library}" not in archive.namelist():
                    raise SystemExit(f"Missing {abi}/{library}")
        if archive.getinfo("assets/u2netp.onnx").file_size != 4574861:
            raise SystemExit("Incorrect bundled segmentation model")
    print("ONNX Runtime release packaging passed")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk")
    check(parser.parse_args().apk)
