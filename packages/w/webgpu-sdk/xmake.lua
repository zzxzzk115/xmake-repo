package("webgpu-sdk")
    set_homepage("https://github.com/zzxzzk115/webgpu-sdk")
    set_description("Reusable WebGPU C/C++ SDK bundle for desktop and WASM.")
    set_license("MIT")

    -- From v0.2.0 the desktop packages are Dawn, one static library (webgpu-sdk-dawn-prebuilt-*); before, they were
    -- wgpu-native. The WASM package keeps its name.
    local function desktop_asset(suffix)
        return function (version)
            local name = version:ge("0.2.0") and "webgpu-sdk-dawn-prebuilt-" or "webgpu-sdk-prebuilt-"
            return tostring(version) .. "/" .. name .. tostring(version) .. "-" .. suffix
        end
    end

    if is_plat("windows") and is_arch("x64", "x86_64") then
        add_urls("https://github.com/zzxzzk115/webgpu-sdk/releases/download/$(version).zip",
                 {version = desktop_asset("windows-x64")})
        add_versions("v0.2.1", "71b5a0747dcac6060d6fe8b9753b800cf40fbc9103022af9ca00a252124b9791")
        add_versions("v0.1.3", "8717da884ea978df0ffc419babea4daa882ccc1c19c1ec6a1f5be98c0ff60e85")
        add_versions("v0.1.2", "11b772d579907e9566e2b6cfc276f2d507cce2c14fa53a450c78e10e61152ec2")
        add_versions("v0.1.1", "b81240fb5f3abef67fb4f790d5bc9752cc4db3737df94f9a0b995c020c891600")
    elseif is_plat("linux") and is_arch("x86_64") then
        add_urls("https://github.com/zzxzzk115/webgpu-sdk/releases/download/$(version).zip",
                 {version = desktop_asset("linux-x86_64")})
        add_versions("v0.2.1", "b7f2c731291d0beeb36af5a8cbfc5cae9a2135fb4ec68274487ea5487806dbda")
        add_versions("v0.1.3", "232b9ae8fe054fdb041a21297ea2201cf08a483fddcf969b77825623f68f86cd")
        add_versions("v0.1.2", "b85956165cfa7ed7dab792d6a864a7e4c16940f5d8244171920d6e358783b45f")
        add_versions("v0.1.1", "851f2ccf2f0ac635d19633cc8a59f754e3d86381fdd7d4216519ab362febb7f9")
    elseif is_plat("macosx") and is_arch("arm64") then
        add_urls("https://github.com/zzxzzk115/webgpu-sdk/releases/download/$(version).zip",
                 {version = desktop_asset("macosx-arm64")})
        add_versions("v0.2.1", "7cbfb2c02a31ba5c2ee674a1485cbba375bfc32288f6216d69802929cf760045")
        add_versions("v0.1.3", "207f22c79849f8d40bed17e2b246a8633b604f8772b561fc913e78f737078c7c")
        add_versions("v0.1.2", "fe9eeae884b689ac253f4e54dcbc948184267041a2e6ddee4fe9bf7bb22ca4c1")
        add_versions("v0.1.1", "9924c56d785554ba6f76a0741adc3cf845af8ef101252239287152328ba32758")
    elseif is_plat("macosx") and is_arch("x86_64") then
        add_urls("https://github.com/zzxzzk115/webgpu-sdk/releases/download/$(version).zip",
                 {version = desktop_asset("macosx-x86_64")})
        add_versions("v0.2.1", "669c16f43af40278df10093b23ded1adfb9375f7ad4071dceaa028f33028042f")
    elseif is_plat("wasm") and is_arch("wasm32") then
        add_urls("https://github.com/zzxzzk115/webgpu-sdk/releases/download/$(version)/webgpu-sdk-prebuilt-$(version)-wasm-wasm32.zip")
        add_versions("v0.2.1", "9d677f538160f2a3fabd3288af103df622a435ae12ebcff5041358111bbe6b2b")
        add_versions("v0.1.3", "173666f1e308f3d637ffe58910c2a6f2018c50a09083321beb6a1dfc233d1d30")
        add_versions("v0.1.2", "0035fe4493b67bf0ae09fa705dc650cd1efff8d570ad81f65878d6739e4873d0")
        add_versions("v0.1.1", "e9188df90c2397dc114c31df4605342a75d7c01425c5c317f97ef7b49ab5e1ad")
    end

    add_includedirs("include", "include/webgpu")

    on_load(function (package)
        package:add("links", "glfw3webgpu")
        if package:is_plat("wasm") then
            -- Emscripten removed -sUSE_WEBGPU; use emdawnwebgpu port to provide <webgpu/webgpu.h>.
            package:add("cflags", "--use-port=emdawnwebgpu", {force = true, public = true})
            package:add("cxxflags", "--use-port=emdawnwebgpu", {force = true, public = true})
            package:add("ldflags", "--use-port=emdawnwebgpu", "-sUSE_GLFW=3", {force = true, public = true})
            return
        end
        package:add("deps", "glfw", {public = true})
        if package:version():ge("0.2.0") then
            -- Dawn, linked statically; what it needs is in the package's README. d3d12.dll, dxgi.dll,
            -- d3dcompiler_47.dll, vulkan-1.dll and libvulkan.so.1 are loaded at run time.
            if package:is_plat("windows") then
                -- webgpu_dawn.lib is built for the MT runtime and webgpu_dawnd.lib for MTd; there is none for MD.
                if package:has_runtime("MD", "MDd") then
                    raise("package(webgpu-sdk): Dawn is built for the static CRT only (MT, MTd), not %s",
                          package:runtimes())
                end
                package:add("links", package:has_runtime("MTd") and "webgpu_dawnd" or "webgpu_dawn")
                package:add("syslinks", "user32", "onecore_apiset", "dxguid")
            else
                package:add("links", "webgpu_dawn")
                if package:is_plat("linux") then
                    package:add("syslinks", "pthread", "dl")
                else
                    package:add("frameworks", "Cocoa", "IOKit", "Foundation", "IOSurface", "QuartzCore", "Metal")
                end
            end
        else
            package:add("links", "wgpu_native")
            package:addenv("PATH", "lib")
            if package:is_plat("windows") then
                package:add("syslinks", "d3dcompiler", "ws2_32", "userenv", "ntdll", "bcrypt", "opengl32", "propsys", "runtimeobject", "ole32", "oleaut32")
            elseif package:is_plat("linux") then
                package:add("syslinks", "dl", "pthread", "m")
            end
            if package:is_plat("linux", "macosx") then
                package:add("rpathdirs", package:installdir("lib"), {public = true})
            end
            if package:is_plat("macosx") then
                package:add("syslinks", "objc")
                package:add("frameworks", "Cocoa", "Metal", "MetalKit", "QuartzCore")
            end
        end
    end)

    on_install(function (package)
        local version = tostring(package:version())
        local pattern = "webgpu-sdk-*prebuilt-" .. version .. "-*"
        local rootdir = os.dirs(pattern)[1] or os.dirs(path.join("prebuilt", pattern))[1]
        assert(rootdir, "package(webgpu-sdk): cannot find prebuilt root directory")
        os.cp(path.join(rootdir, "*"), package:installdir())
    end)

    on_test(function (package)
        if package:is_plat("wasm") then
            return
        end
        if package:is_cross() then
            return
        end

        assert(package:check_cxxsnippets({test = [[
            #include <GLFW/glfw3.h>
            #include <glfw3webgpu.h>
            #include <webgpu/webgpu.h>

            void test()
            {
                auto init_fn = &glfwInit;
                auto surface_fn = &glfwGetWGPUSurface;

                WGPUInstanceDescriptor desc{};
                WGPUInstance instance = wgpuCreateInstance(&desc);
                (void)instance;
                (void)init_fn;
                (void)surface_fn;
            }
        ]]}, {configs = {languages = "c++20"}}))
    end)
