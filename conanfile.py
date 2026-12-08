from conan import ConanFile
from conan.tools.cmake import cmake_layout

# Módulos de OpenCV que Nimble no usa (solo usa core, imgproc e imgcodecs)
OPENCV_OFF = [
    "calib3d", "dnn", "features2d", "flann", "gapi", "highgui", "ml",
    "objdetect", "photo", "stitching", "video", "videoio",
    "with_ffmpeg", "with_protobuf", "with_tesseract", "with_openexr",
    "with_jpeg2000", "with_tiff", "with_webp", "with_eigen",
    "with_quirc", "with_flatbuffers",
]


class Nimble(ConanFile):
    settings = "os", "compiler", "build_type", "arch"
    generators = "CMakeDeps", "CMakeToolchain"
    requires = "opencv/4.14.0", "yaml-cpp/0.9.0"
    default_options = {f"opencv/*:{opt}": False for opt in OPENCV_OFF}

    def layout(self):
        cmake_layout(self)
