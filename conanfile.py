from conan import ConanFile
from conan.tools.cmake import cmake_layout


class NimbleRecipe(ConanFile):
    """Open-source dependencies of Nimble, built as static .lib files.

    Everything here ends up inside nimble.exe. The proprietary SDKs
    (H3D/HAPI and Irisbond) only ship as DLLs and live in third_party/.
    """

    settings = "os", "compiler", "build_type", "arch"
    generators = "CMakeDeps", "CMakeToolchain"

    default_options = {
        # --- Qt: static, only qtbase (Core, Gui, Widgets, OpenGL, Network) ---
        "qt/*:shared": False,
        "qt/*:opengl": "desktop",
        "qt/*:openssl": False,       # Windows uses the native Schannel TLS backend
        "qt/*:with_sqlite3": False,
        "qt/*:with_pq": False,
        "qt/*:with_odbc": False,
        "qt/*:with_mysql": False,
        "qt/*:with_openal": False,
        "qt/*:with_icu": False,
        # --- OpenCV: static, only core + imgproc + imgcodecs are used ---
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
        # --- yaml-cpp: static ---
        "yaml-cpp/*:shared": False,
    }

    def requirements(self):
        self.requires("qt/6.8.5")
        self.requires("opencv/4.14.0")
        self.requires("yaml-cpp/0.9.0")

    def validate(self):
        from conan.errors import ConanInvalidConfiguration
        if self.settings.os != "Windows" or self.settings.arch != "x86_64":
            raise ConanInvalidConfiguration("Nimble is Windows x64 only (H3D / Irisbond SDKs)")
        # HAPI/H3DUtil are prebuilt with MSVC and the dynamic CRT: we must match it.
        if self.settings.compiler != "msvc":
            raise ConanInvalidConfiguration("Nimble must be built with MSVC (Visual Studio 2019/2022)")
        if self.settings.get_safe("compiler.runtime") == "static":
            raise ConanInvalidConfiguration("Use compiler.runtime=dynamic: the H3D DLLs use the dynamic CRT")

    def layout(self):
        cmake_layout(self)
