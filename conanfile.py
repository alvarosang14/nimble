from conan import ConanFile
from conan.tools.cmake import CMakeToolchain, cmake_layout


class NimbleRecipe(ConanFile):
    """
        Open-source dependencies of Nimble, built as static .lib files.
    """

    settings = "os", "compiler", "build_type", "arch"
    generators = "CMakeDeps"

    default_options = {
        "opencv/*:shared": False,
        "opencv/*:calib3d": False,
        "opencv/*:dnn": False,
        "opencv/*:features2d": False,
        "opencv/*:flann": False,
        "opencv/*:gapi": False,
        "opencv/*:highgui": False,
        "opencv/*:ml": False,
        "opencv/*:objdetect": False,
        "opencv/*:photo": False,
        "opencv/*:stitching": False,
        "opencv/*:video": False,
        "opencv/*:videoio": False,
        "opencv/*:with_ffmpeg": False,
        "opencv/*:with_protobuf": False,
        "opencv/*:with_tesseract": False,
        "opencv/*:with_openexr": False,
        "opencv/*:with_jpeg2000": False,
        "opencv/*:with_tiff": False,
        "opencv/*:with_webp": False,
        "opencv/*:with_eigen": False,
        "opencv/*:with_quirc": False,
        "opencv/*:with_flatbuffers": False,
        "yaml-cpp/*:shared": False,
    }

    def requirements(self):
        self.requires("opencv/4.14.0")
        self.requires("yaml-cpp/0.9.0")

    def validate(self):
        from conan.errors import ConanInvalidConfiguration
        if self.settings.os != "Windows" or self.settings.arch != "x86_64":
            raise ConanInvalidConfiguration("Nimble is Windows x64 only (H3D / Irisbond SDKs)")
        if self.settings.compiler != "msvc":
            raise ConanInvalidConfiguration("Nimble must be built with MSVC (Visual Studio 2019/2022)")
        if self.settings.get_safe("compiler.runtime") == "static":
            raise ConanInvalidConfiguration("Use compiler.runtime=dynamic: the H3D DLLs use the dynamic CRT")

    def generate(self):
        tc = CMakeToolchain(self)
        tc.user_presets_path = False   # keep CMakeUserPresets.json out of the repo root
        tc.generate()

    def layout(self):
        cmake_layout(self)
